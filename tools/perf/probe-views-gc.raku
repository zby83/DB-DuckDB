use DB::DuckDB;
use nqp;

my $rounds = (%*ENV<ROUNDS> // 120).Int;
my $rows   = (%*ENV<ROWS> // 200_000).Int;
my $gc-each = (%*ENV<GC> // 1).Int;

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
    my $r = $c.query('SELECT id, k, s FROM big');
    my @v = $r.column-views;
    $sum += @v[0].sum;
    $sum += @v[2].count;
    $r.free;
    nqp::collectgarbage if $gc-each;
    if $i % 20 == 0 || $i == $rounds - 1 {
        note "round $i rss=" ~ rss-mb() ~ " sum=$sum";
    }
}
nqp::collectgarbage;
note "after final gc rss=" ~ rss-mb();
note "GC DONE rounds=$rounds rows=$rows gc=$gc-each sum=$sum";
