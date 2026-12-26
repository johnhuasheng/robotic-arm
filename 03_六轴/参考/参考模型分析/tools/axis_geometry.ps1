param([Parameter(Mandatory=$true)][ValidateSet('robotopia','R350')][string]$Model,[double]$GroundY=0)
# Geometry of joint axis lines (mm) taken from joints_<Model>.csv; output <Model>\<Model>_geometry.txt
$ErrorActionPreference='Stop'
$out=Split-Path $PSScriptRoot -Parent
$rows=Import-Csv (Join-Path $PSScriptRoot "joints_$Model.csv")
$J=@{}; foreach($r in $rows){ $d=@(([double]$r.dx),([double]$r.dy),([double]$r.dz)); $n=[math]::Sqrt($d[0]*$d[0]+$d[1]*$d[1]+$d[2]*$d[2]); $J[$r.joint]=@{p=@([double]$r.px,[double]$r.py,[double]$r.pz);d=@(($d[0]/$n),($d[1]/$n),($d[2]/$n))} }
function sub($a,$b){ @(($a[0]-$b[0]),($a[1]-$b[1]),($a[2]-$b[2])) }
function add($a,$b){ @(($a[0]+$b[0]),($a[1]+$b[1]),($a[2]+$b[2])) }
function mul($a,$s){ @(($a[0]*$s),($a[1]*$s),($a[2]*$s)) }
function dot($a,$b){ $a[0]*$b[0]+$a[1]*$b[1]+$a[2]*$b[2] }
function cross($a,$b){ @(($a[1]*$b[2]-$a[2]*$b[1]),($a[2]*$b[0]-$a[0]*$b[2]),($a[0]*$b[1]-$a[1]*$b[0])) }
function norm($a){ [math]::Sqrt((dot $a $a)) }
function ang($a,$b){ [math]::Acos([math]::Min([double]1.0,[double][math]::Abs((dot $a $b))))*180/[math]::PI }
# shortest distance between two lines and the feet of the common perpendicular
function linedist($A,$B){
 $w=sub $A.p $B.p; $qa=dot $A.d $A.d; $qb=dot $A.d $B.d; $qc=dot $B.d $B.d; $dd=dot $A.d $w; $e=dot $B.d $w; $den=$qa*$qc-$qb*$qb
 if([math]::Abs($den) -lt 1e-9){ $s=0; $t=$e/$qc } else { $s=($qb*$e-$qc*$dd)/$den; $t=($qa*$e-$qb*$dd)/$den }
 $pa=add $A.p (mul $A.d $s); $pb=add $B.p (mul $B.d $t)
 @{dist=(norm (sub $pa $pb)); pa=$pa; pb=$pb; s=$s; t=$t}
}
function pointline($P,$L){ $v=sub $P $L.p; norm (sub $v (mul $L.d (dot $v $L.d))) }
function f($x){ $x.ToString('0.0') }
function fv($v){ '(' + (($v | ForEach-Object { $_.ToString('0.0') }) -join ', ') + ')' }
$o=New-Object Collections.Generic.List[string]
$o.Add("Model=$Model  ground y=$GroundY mm  (lengths mm, angles deg; source: tools\joints_$Model.csv)")
foreach($k in 'J1','J2','J3','J4','J5','J6'){ $o.Add("$k point=$(fv $J[$k].p) dir=$(fv (mul $J[$k].d 1000))/1000") }
$o.Add('--- consecutive axes: angle, common-perpendicular distance')
$pairs=@(@('J1','J2'),@('J2','J3'),@('J3','J4'),@('J4','J5'),@('J5','J6'),@('J4','J6'))
foreach($p in $pairs){ $r=linedist $J[$p[0]] $J[$p[1]]; $o.Add("$($p[0])-$($p[1]): angle=$(f (ang $J[$p[0]].d $J[$p[1]].d))  dist=$(f $r.dist)") }
# shoulder: horizontal offset of J2 from J1 and height of J2 above ground (along J1 axis)
$r12=linedist $J['J1'] $J['J2']
$h2=(dot (sub $r12.pb @(0,$GroundY,0)) $J['J1'].d)
$o.Add("Shoulder: J2 offset from J1 axis (common perpendicular) a1=$(f $r12.dist); J2 height above ground along J1 = $(f $h2)")
$r23=linedist $J['J2'] $J['J3']; $o.Add("Upper arm: J2-J3 parallel-axis distance a2=$(f $r23.dist)")
# wrist centre: least-squares point nearest to J4,J5,J6
$M=@(@(0,0,0),@(0,0,0),@(0,0,0)); $bv=@(0,0,0)
foreach($k in 'J4','J5','J6'){ $d=$J[$k].d; $p=$J[$k].p
 for($i=0;$i -lt 3;$i++){ for($jj=0;$jj -lt 3;$jj++){ $M[$i][$jj]+= ($(if($i -eq $jj){1}else{0}) - $d[$i]*$d[$jj]) } }
 $proj=sub $p (mul $d (dot $p $d)); for($i=0;$i -lt 3;$i++){ $bv[$i]+=$proj[$i] } }
$det={param($m) $m[0][0]*($m[1][1]*$m[2][2]-$m[1][2]*$m[2][1])-$m[0][1]*($m[1][0]*$m[2][2]-$m[1][2]*$m[2][0])+$m[0][2]*($m[1][0]*$m[2][1]-$m[1][1]*$m[2][0])}
$D=& $det $M; $W=@(0,0,0)
for($c=0;$c -lt 3;$c++){ $Mc=@(@($M[0][0],$M[0][1],$M[0][2]),@($M[1][0],$M[1][1],$M[1][2]),@($M[2][0],$M[2][1],$M[2][2])); for($i=0;$i -lt 3;$i++){ $Mc[$i][$c]=$bv[$i] }; $W[$c]=(& $det $Mc)/$D }
$o.Add("Wrist centre W (LSQ of J4,J5,J6) = $(fv $W); distances to J4/J5/J6 lines = $(f (pointline $W $J['J4'])) / $(f (pointline $W $J['J5'])) / $(f (pointline $W $J['J6']))")
# elbow: J3-J4 common perpendicular (offset a3) and forearm length d4 from that foot to W along J4
$r34=linedist $J['J3'] $J['J4']
$d4=dot (sub $W $r34.pb) $J['J4'].d
$o.Add("Elbow: J3-J4 common perpendicular a3=$(f $r34.dist); forearm d4 (foot on J4 -> W along J4)=$(f ([math]::Abs($d4)))")
$lat=dot (sub $W $r23.pb) $J['J2'].d
$o.Add("Lateral (along J2 axis) offset of W from foot of J2-J3 perpendicular = $(f $lat)")
$o.Add("W lateral offset from plane through J1 axis with normal J2 = $(f (dot (sub $W $J['J1'].p) $J['J2'].d))")
$d6=[math]::Abs((dot (sub $J['J6'].p $W) $J['J6'].d)); $o.Add("J6 reference point (see source) distance from W along J6 = $(f $d6)")
$Wh=pointline $W $J['J1']; $Wy=dot (sub $W @(0,$GroundY,0)) $J['J1'].d
$o.Add("Current pose: W horizontal radius from J1 axis=$(f $Wh), W height=$(f $Wy)")
$rwc=$r12.dist+$r23.dist+[math]::Sqrt($r34.dist*$r34.dist+$d4*$d4)
$o.Add("Reach estimate (planar, arm fully stretched, ignores lateral offsets): wrist centre radius ~ a1+a2+sqrt(a3^2+d4^2) = $(f $rwc); + J6 ref distance = $(f ($rwc+$d6))")
$v23=sub $r23.pb $r23.pa; $o.Add("Upper arm tilt from J1 axis in current pose = $(f ([math]::Acos((dot $v23 $J['J1'].d)/(norm $v23))*180/[math]::PI))")
if($J.ContainsKey('LinkA')){
 $crank=(linedist $J['J2'] $J['LinkA']).dist; $rocker=(linedist $J['J3'] $J['LinkB']).dist; $coupler=(linedist $J['LinkA'] $J['LinkB']).dist
 $o.Add("Linkage: ground(J2-J3)=$(f $r23.dist) crank(J2-LinkA)=$(f $crank) coupler(LinkA-LinkB)=$(f $coupler) rocker(J3-LinkB)=$(f $rocker)")
}
foreach($k in ($J.Keys | Where-Object { $_ -like 'M*' } | Sort-Object)){
 $best=$null; foreach($jn in 'J1','J2','J3','J4','J5','J6'){ $an=ang $J[$k].d $J[$jn].d; if($an -lt 1){ $dd=(linedist $J[$k] $J[$jn]).dist; if($best -eq $null -or $dd -lt $best.d){ $best=@{j=$jn;d=$dd} } } }
 if($best){ $o.Add("$k parallel to $($best.j), axis offset=$(f $best.d)") } else { $o.Add("$k not parallel to any joint axis") }
}
$file=Join-Path (Join-Path $out $Model) "$($Model)_geometry.txt"
[IO.File]::WriteAllLines($file,$o,(New-Object Text.UTF8Encoding($true)))
$o
