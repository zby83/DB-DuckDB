use DB::DuckDB;

my $rounds  = (%*ENV<ROUNDS>  // 150).Int;
my $rows    = (%*ENV<ROWS>    // 200_000).Int;
my $variant = %*ENV<VARIANT>  // 'views';

my $db = DB::DuckDB.new;
my $c  = $db.connect;
$c.execute("CREATE TABLE big AS SELECT i::BIGINT AS id, (i % 1000)::INT AS k, repeat('y', 40) AS s FROM range($rows) tbl(i)");

sub rss-mb(--> Int) {
    my $pid = $*PID;
    my $out = qqx{powershell -NoProfile -Command "(Get-Process -Id $pid).WorkingSet64"} .trim;
    $out.Numeric ?? ($out.Numeric / 1048576).Int !! 0;
}

my $sum = 0;
for ^$rounds -> $i {
    my $r = $c.query('SELECT id, k FROM big');
    if $variant eq 'views' {
        my @v = $r.column-views;
        $sum += @v[0].sum;
        $sum += @v[1].sum;
    }
    elsif $variant eq 'view-raw-only' {
        my @v = $r.column-views;   # build the views, read nothing
    }
    elsif $variant eq 'chunks' {
        my $n = 0;
        for $r.chunks -> $chunk { $n += $chunk.rows }
        $sum += $n;
    }
    $r.free;
    note "round $i rss=" ~ rss-mb() ~ " sum=$sum" if $i % 25 == 0 || $i == $rounds - 1;
}
note "PROBE2 DONE variant=$variant rounds=$rounds rows=$rows sum=$sum";
