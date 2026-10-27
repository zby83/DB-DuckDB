use NativeCall;
use DB::DuckDB::Native;
use DB::DuckDB::Error;

#| Bulk-load handle over DuckDB's C appender.
#|
#|     my $ap = $db.appender('measurements');
#|     $ap.append-row(1, 'x', 1.5);
#|     $ap.append-row([2, 'y', 2.5]);   # a single Positional is unpacked
#|     $ap.free;                        # flush + close + destroy
#|
#| Values are dispatched on their Raku type: `Bool` -> `duckdb_append_bool`,
#| `Int` -> `int64`, `Num`/`Rat` -> `double`, `Str`/anything else -> varchar
#| (DuckDB casts it at the column type), `Blob` -> blob and undefined ->
#| NULL.  Rows are buffered by DuckDB and committed when the appender is
#| flushed or closed; wrap the whole load in a transaction when you need it
#| to be atomic (`Connection.insert-rows` and `Connection.execute-many` do
#| that for you).
unit class DB::DuckDB::Appender;

has DuckDB-Appender $!handle;
has Str $.table is required;
has Str $.schema;
has Bool $!alive = True;
has Bool $!closed = False;
has Int $!rows = 0;
has Int $!width = 0;

#| Largest value `int64` can hold.  Anything wider goes through the varchar
#| path so DuckDB can widen it to HUGEINT/DECIMAL instead of wrapping.
my constant INT64-MIN = -9223372036854775808;
my constant INT64-MAX =  9223372036854775807;

#| Open an appender on `$table`.  `$schema` is optional: DuckDB uses the
#| connection's default schema when it is not given.
method open(DuckDB-Connection $connection, Str:D $table, Str :$schema --> DB::DuckDB::Appender)
{
    my Pointer $schema-ptr = Pointer;
    my $schema-buf;

    if $schema.defined && $schema.chars {
        my $bytes = $schema.encode('utf-8');
        my CArray[uint8] $buf .= allocate($bytes.elems + 1);
        $buf[$_] = $bytes[$_] for ^$bytes.elems;
        $buf[$bytes.elems] = 0;
        $schema-buf = $buf;
        $schema-ptr = nativecast(Pointer, $buf);
    }

    my DuckDB-Appender $handle .= new;
    my $rc = duckdb-appender-create($connection, $schema-ptr, $table, $handle);

    if $rc != DuckDBSuccess {
        my $msg = $handle.Bool
            ?? take-cstr(duckdb-appender-error($handle))
            !! '';
        duckdb-appender-destroy($handle) if $handle.Bool;
        die DB::DuckDB::Error.new(
            :code($rc),
            message => ($msg.chars ?? $msg !! "cannot open an appender for table '{$table}'"),
        );
    }

    # NOTE: `self.bless(:$handle)` silently drops the pointer 鈥?a `CPointer`
    # repr attribute is re-created (null) when passed through `bless`.  The
    # handle must be assigned to the attribute *after* construction.
    my $self = self.bless(:$table, :$schema);
    $self!set-handle($handle);
    $self!init-width;
    $self;
}

method !set-handle(DuckDB-Appender $handle --> Nil)
{
    $!handle = $handle;
}

method !init-width(--> Nil)
{
    $!width = duckdb-appender-column-count($!handle).Int;
}

method !check(int32 $code, Str $what --> Nil)
{
    return if $code == DuckDBSuccess;

    my $msg = take-cstr(duckdb-appender-error($!handle));
    die DB::DuckDB::Error.new(
        :$code,
        message => ($msg.chars ?? $msg !! $what),
    );
}

method !append-value($value --> Nil)
{
    unless $value.defined {
        my $rc = duckdb-append-null($!handle);
        self!check($rc, 'append null failed') unless $rc == DuckDBSuccess;
        return;
    }

    given $value {
        when Bool {
            my $rc = duckdb-append-bool($!handle, $value);
            self!check($rc, 'append boolean failed') unless $rc == DuckDBSuccess;
        }
        when Int {
            if INT64-MIN <= $value <= INT64-MAX {
                my $rc = duckdb-append-int64($!handle, $value);
                self!check($rc, 'append integer failed') unless $rc == DuckDBSuccess;
            }
            else {
                my $rc = duckdb-append-varchar($!handle, $value.Str);
                self!check($rc, 'append wide integer failed') unless $rc == DuckDBSuccess;
            }
        }
        when Rat {
            # A Rat whose denominator only has 2/5 factors has an exact finite
            # decimal expansion (e.g. `1.25` or `0.5`), so hand it to DuckDB as
            # text: `DECIMAL` columns keep the exact value and `DOUBLE` columns
            # parse it the same way the SQL literal would.  Everything else
            # (1/3, ...) has no exact text form -> go through double.
            my $rest = $value.denominator;
            $rest = $rest div 2 while $rest > 1 && $rest % 2 == 0;
            $rest = $rest div 5 while $rest > 1 && $rest % 5 == 0;
            my $rc = $rest == 1
                ?? duckdb-append-varchar($!handle, $value.Str)
                !! duckdb-append-double($!handle, $value.Num);
            self!check($rc, 'append decimal failed') unless $rc == DuckDBSuccess;
        }
        when Num | FatRat {
            my $rc = duckdb-append-double($!handle, $value.Num);
            self!check($rc, 'append number failed') unless $rc == DuckDBSuccess;
        }
        when Str {
            my $rc = duckdb-append-varchar($!handle, $value);
            self!check($rc, 'append string failed') unless $rc == DuckDBSuccess;
        }
        when Blob {
            my $len = $value.elems;
            my CArray[uint8] $buf .= allocate($len || 1);
            $buf[$_] = $value[$_] for ^$len;
            my $rc = duckdb-append-blob($!handle, $buf, $len.Int);
            self!check($rc, 'append blob failed') unless $rc == DuckDBSuccess;
        }
        default {
            my $rc = duckdb-append-varchar($!handle, $value.Str);
            self!check($rc, 'append value failed') unless $rc == DuckDBSuccess;
        }
    }
}

#| Append one row.  Accepts either a list of values (`append-row(1, 'a')`)
#| or a single Positional (`append-row(@row)`).  Columns beyond the supplied
#| values get their DEFAULT (NULL when the column has none).
multi method append-row(*@values --> Nil)
{
    my @vals = @values.elems == 1 && @values.head ~~ Positional
        ?? @values.head.List
        !! @values.List;

    self!assert-alive;

    if $!width > 0 && @vals.elems > $!width {
        die DB::DuckDB::Error.new(
            message => "row has {@vals.elems} values but table '{$!table}' has {$!width} columns",
        );
    }

    self!append-value($_) for @vals;
    if @vals.elems < $!width {
        for ^($!width - @vals.elems) {
            my $rc = duckdb-append-default($!handle);
            self!check($rc, 'append default failed') unless $rc == DuckDBSuccess;
        }
    }

    my $rc = duckdb-appender-end-row($!handle);
    self!check($rc, 'end row failed') unless $rc == DuckDBSuccess;

    $!rows++;
}

#| Append one row given as a single Positional -- the form used by the
#| bulk-loading paths, which already have the values in a list.
multi method append-row(@values --> Nil)
{
    self!assert-alive;

    if $!width > 0 && @values.elems > $!width {
        die DB::DuckDB::Error.new(
            message => "row has {@values.elems} values but table '{$!table}' has {$!width} columns",
        );
    }

    self!append-value($_) for @values;

    if @values.elems < $!width {
        for ^($!width - @values.elems) {
            my $rc = duckdb-append-default($!handle);
            self!check($rc, 'append default failed') unless $rc == DuckDBSuccess;
        }
    }

    my $rc = duckdb-appender-end-row($!handle);
    self!check($rc, 'end row failed') unless $rc == DuckDBSuccess;

    $!rows++;
}

#| Append many rows in one call; each element is a Positional.
multi method append-rows(@rows --> Int)
{
    self.append-row($_) for @rows;
    $!rows;
}

#| Push buffered rows into the table without closing the appender.
method flush(--> Nil)
{
    self!assert-alive;
    self!check(duckdb-appender-flush($!handle), 'flush failed');
}

#| Flush and close: no further rows can be appended afterwards.
method close(--> Nil)
{
    self!assert-alive;
    self!check(duckdb-appender-close($!handle), 'close failed');
    $!closed = True;
}

#| Flush, close and destroy the handle.  Idempotent.
#|
#| Rows are only really validated when the appender is flushed, so this is
#| where a duplicate key / failed cast surfaces: the error is raised instead
#| of being swallowed, otherwise a bulk load could look successful while
#| writing nothing.
method free(--> Nil)
{
    return unless $!alive;
    $!alive = False;
    return unless $!handle.Bool;

    my int32 $code = DuckDBSuccess;
    my Str $msg = '';

    unless $!closed {
        $code = duckdb-appender-close($!handle);
        $!closed = True;
        $msg = take-cstr(duckdb-appender-error($!handle)) if $code != DuckDBSuccess;
        $msg = '' unless $msg.defined;
    }

    my $err = $code != DuckDBSuccess;
    duckdb-appender-destroy($!handle);

    if $err {
        die DB::DuckDB::Error.new(
            :code($code),
            message => ($msg.chars ?? $msg !! 'appender flush failed'),
        );
    }
}

#| Number of rows appended so far (buffered rows included).
method rows(--> Int) { $!rows }

#| Column count of the target table, as reported by DuckDB.
method width(--> Int) { $!width }

#| True while rows can still be appended (not closed, not freed).
method alive(--> Bool) { $!alive && !$!closed && $!handle.Bool }

submethod DESTROY()
{
    try self.free;
}

method !assert-alive(--> Nil)
{
    die DB::DuckDB::Error.new(message => 'appender has already been freed')
        unless $!alive;
    die DB::DuckDB::Error.new(message => "appender for table '{$!table}' has already been closed")
        if $!closed;
}
