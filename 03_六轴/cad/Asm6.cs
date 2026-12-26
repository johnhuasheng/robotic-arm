using System;
using System.IO;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using SolidWorks.Interop.sldworks;
using SolidWorks.Interop.swconst;
// 3c: assembly with joint mates, posing from SPEC forward kinematics, interference and views.
public static class Asm6 {
 static ISldWorks sw; static IMathUtility mu; static IModelDoc2 m; static IAssemblyDoc a; static StringBuilder R;
 const double MM = 0.001; const int X = 0, Y = 1, Z = 2;
 // SPEC v3.0: J3/J5 direct drives; M3 rides on the upper arm (body 2); crank, coupler and belt removed
 static readonly string[][] parts = {
  new[]{"base","0"}, new[]{"turret","1"}, new[]{"m1","1"}, new[]{"m2","1"}, new[]{"upper_arm","2"}, new[]{"m3","2"},
  new[]{"elbow","3"}, new[]{"m4","3"}, new[]{"forearm","4"}, new[]{"m5","4"}, new[]{"wrist","5"}, new[]{"m6","5"},
  new[]{"flange","6"}, new[]{"gripper","6"} };
 static Dictionary<string, IComponent2> C = new Dictionary<string, IComponent2>();
 static void Connect() {
  try { sw = (ISldWorks)Marshal.GetActiveObject("SldWorks.Application"); }
  catch { sw = (ISldWorks)Activator.CreateInstance(Type.GetTypeFromProgID("SldWorks.Application")); }
  sw.Visible = true; sw.UserControl = true; mu = (IMathUtility)sw.GetMathUtility();
 }
 // ---------- kinematics (SPEC_3a v2 section 4), SI ----------
 static double[,] Rx(double t) { double c = Math.Cos(t), s = Math.Sin(t); return new double[,] { { 1, 0, 0 }, { 0, c, -s }, { 0, s, c } }; }
 static double[,] Ry(double t) { double c = Math.Cos(t), s = Math.Sin(t); return new double[,] { { c, 0, s }, { 0, 1, 0 }, { -s, 0, c } }; }
 static double[,] Rz(double t) { double c = Math.Cos(t), s = Math.Sin(t); return new double[,] { { c, -s, 0 }, { s, c, 0 }, { 0, 0, 1 } }; }
 static double[,] Mul(double[,] A, double[,] B) { var M = new double[3, 3]; for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) for (int k = 0; k < 3; k++) M[i, j] += A[i, k] * B[k, j]; return M; }
 static double[] Mv(double[,] A, double[] v) { var r = new double[3]; for (int i = 0; i < 3; i++) for (int k = 0; k < 3; k++) r[i] += A[i, k] * v[k]; return r; }
 static double[] Add(double[] u, double[] v) { return new[] { u[0] + v[0], u[1] + v[1], u[2] + v[2] }; }
 static Dictionary<string, Tuple<double[,], double[]>> Frames(double[] qd) {
  double[] q = new double[6]; for (int i = 0; i < 6; i++) q[i] = qd[i] * Math.PI / 180;
  double d1 = .2, a1 = .06, a2 = .25, a3 = .04, d4 = .22, cr = .06, g = 165 * Math.PI / 180;
  var R1 = Ry(q[0]); var R2 = Mul(R1, Rz(q[1])); var R3 = Mul(R1, Rz(q[1] + q[2]));
  var R4 = Mul(R3, Rx(q[3])); var R5 = Mul(R4, Rz(q[4])); var R6 = Mul(R5, Rx(q[5]));
  double[] J2 = Mv(R1, new[] { a1, d1, 0 }); double[] J3 = Add(J2, Mv(R2, new[] { a2, 0, 0 }));
  double[] J4 = Add(J3, Mv(R3, new[] { 0, a3, 0 })); double[] W = Add(J4, Mv(R3, new[] { d4, 0, 0 }));
  double th = g + q[1] + q[2];
  double[] cq = { cr * Math.Cos(th), cr * Math.Sin(th), 0 }, c0 = { cr * Math.Cos(g), cr * Math.Sin(g), 0 };
  double[] rc = Mv(Rz(q[1]), c0); double[] co = Add(J2, Mv(R1, new[] { cq[0] - rc[0], cq[1] - rc[1], 0 }));
  var F = new Dictionary<string, Tuple<double[,], double[]>>();
  F["0"] = Tuple.Create(Rz(0), new double[3]); F["1"] = Tuple.Create(R1, new double[3]);
  F["2"] = Tuple.Create(R2, J2); F["3"] = Tuple.Create(R3, J3); F["4"] = Tuple.Create(R4, J4);
  F["5"] = Tuple.Create(R5, W); F["6"] = Tuple.Create(R6, W);
  F["crank"] = Tuple.Create(Mul(R1, Rz(q[1] + q[2])), J2); F["coupler"] = Tuple.Create(R2, co);
  return F;
 }
 // read-only: largest deviation of a loaded assembly from the SPEC zero pose (3f drawings show the in-memory state)
 public static double ZeroPoseDeviation(IAssemblyDoc asm) {
  Connect(); var F = Frames(new double[6]); double dev = 0;
  foreach (object o in (object[])asm.GetComponents(true)) {
   var c = (IComponent2)o; string n = c.Name2; n = n.Substring(0, n.LastIndexOf('-'));
   var p = Array.Find(parts, x => x[0] == n); if (p == null) throw new Exception("unexpected component " + c.Name2);
   dev = Math.Max(dev, Deviation(c, F[p[1]]));
  }
  return dev;
 }
 static MathTransform Tf(double[,] Rm, double[] p) {   // SW stores R transposed, row-major (p' = p*Rt + t)
  double[] d = { Rm[0, 0], Rm[1, 0], Rm[2, 0], Rm[0, 1], Rm[1, 1], Rm[2, 1], Rm[0, 2], Rm[1, 2], Rm[2, 2], p[0], p[1], p[2], 1, 0, 0, 0 };
  return (MathTransform)mu.CreateTransform(d);
 }
 static double Deviation(IComponent2 c, Tuple<double[,], double[]> f) { // map two local points, compare with R*x+p
  double dev = 0;
  foreach (double[] x in new[] { new[] { .1, .05, .02 }, new[] { -.03, .07, -.09 } }) {
   double[] got = (double[])((MathPoint)((MathPoint)mu.CreatePoint(x)).MultiplyTransform(c.Transform2)).ArrayData;
   double[] exp = Add(Mv(f.Item1, x), f.Item2);
   for (int k = 0; k < 3; k++) dev = Math.Max(dev, Math.Abs(got[k] - exp[k]));
  }
  return dev;
 }
 static double Pose(double[] qd, bool rebuild) {
  var F = Frames(qd);
  foreach (var p in parts) C[p[0]].Transform2 = Tf(F[p[1]].Item1, F[p[1]].Item2);
  if (rebuild) m.ForceRebuild3(false);
  double dev = 0; foreach (var p in parts) dev = Math.Max(dev, Deviation(C[p[0]], F[p[1]]));
  return dev;
 }
 // ---------- selection helpers ----------
 static IEntity Cyl(string comp, int axis, double u, double v, double r) {
  IComponent2 c = C[comp]; IPartDoc pd = (IPartDoc)c.GetModelDoc2();
  foreach (object bo in (object[])pd.GetBodies2((int)swBodyType_e.swSolidBody, true))
   foreach (object fo in (object[])((IBody2)bo).GetFaces()) {
    ISurface s = (ISurface)((IFace2)fo).GetSurface(); if (!s.IsCylinder()) continue;
    double[] cp = (double[])s.CylinderParams;
    if (Math.Abs(cp[6] - r * MM) > 1e-7 || Math.Abs(Math.Abs(cp[3 + axis]) - 1) > 1e-9) continue;
    int iu = axis == 0 ? 1 : 0, iv = axis == 2 ? 1 : 2;
    if (Math.Abs(cp[iu] - u * MM) < 1e-7 && Math.Abs(cp[iv] - v * MM) < 1e-7) return (IEntity)c.GetCorrespondingEntity(fo);
   }
  throw new Exception("cylinder not found: " + comp + " axis " + axis + " (" + u + "," + v + ") r" + r);
 }
 static IFeature Plane(string comp, int axis) {
  IFeature f = (IFeature)C[comp].FirstFeature();
  while (f != null) {
   if (f.GetTypeName2() == "RefPlane") {
    double[] t = (double[])((IRefPlane)f.GetSpecificFeature2()).Transform.ArrayData;
    if (Math.Abs(Math.Abs(t[6 + axis]) - 1) < 1e-9 && Math.Abs(t[9 + axis]) < 1e-12) return f;
   }
   f = (IFeature)f.GetNextFeature();
  }
  throw new Exception("plane not found " + comp + " " + axis);
 }
 static ISelectData Sd() { var d = (ISelectData)((ISelectionMgr)m.SelectionManager).CreateSelectData(); d.Mark = 1; return d; }
 static void Mate(string label, int type, Func<bool> select) {
  m.ClearSelection2(true);
  if (!select()) throw new Exception(label + ": selection failed");
  int err; IMate2 mt = a.AddMate5(type, (int)swMateAlign_e.swMateAlignCLOSEST, false, 0, 0, 0, 1, 1, 0, 0, 0, false, false, 0, out err);
  R.AppendLine("mate " + label + " type=" + type + " err=" + err + " ok=" + (mt != null));
  if (mt == null || err != (int)swAddMateError_e.swAddMateError_NoError) throw new Exception(label + ": AddMate5 failed err=" + err);
 }
 static void Concentric(string label, IEntity e1, IEntity e2) {
  Mate(label, (int)swMateType_e.swMateCONCENTRIC, () => e1.Select4(false, (SelectData)Sd()) && e2.Select4(true, (SelectData)Sd()));
 }
 static void Coplanar(string label, string c1, string c2, int axis) {
  IFeature p1 = Plane(c1, axis), p2 = Plane(c2, axis);
  Mate(label, (int)swMateType_e.swMateCOINCIDENT, () => p1.Select2(false, 1) && p2.Select2(true, 1));
 }
 static void Lock(string c1, string c2) {
  Mate("lock " + c1 + "-" + c2, (int)swMateType_e.swMateLOCK, () => C[c1].Select4(false, (SelectData)Sd(), false) && C[c2].Select4(true, (SelectData)Sd(), false));
 }
 // ---------- build ----------
 public static string Build(string dir) {
  Connect(); R = new StringBuilder();
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  IModelDoc2 old = (IModelDoc2)sw.GetOpenDocumentByName(asmPath);
  if (old != null) { if (old.GetSaveFlag()) throw new Exception("robot6.SLDASM open with unsaved changes"); sw.CloseDoc(old.GetTitle()); }
  var opened = new List<IModelDoc2>();
  foreach (var p in parts) {
   int e = 0, w = 0; var d = (IModelDoc2)sw.OpenDoc6(Path.Combine(dir, p[0] + ".SLDPRT"), (int)swDocumentTypes_e.swDocPART, 1, "", ref e, ref w);
   if (d == null) throw new Exception("open failed " + p[0] + " e=" + e); opened.Add(d);
  }
  m = (IModelDoc2)sw.NewDocument(sw.GetUserPreferenceStringValue((int)swUserPreferenceStringValue_e.swDefaultTemplateAssembly), 0, 0, 0);
  if (m == null) throw new Exception("assembly template failed"); a = (IAssemblyDoc)m; C.Clear();
  foreach (var p in parts) {
   IComponent2 c = a.AddComponent5(Path.Combine(dir, p[0] + ".SLDPRT"), 0, "", false, "", 0, 0, 0);
   if (c == null) throw new Exception("AddComponent5 failed " + p[0]); C[p[0]] = c;
  }
  R.AppendLine("zero-pose placement deviation before mates = " + Pose(new double[6], false).ToString("e3") + " m");
  m.ClearSelection2(true); C["base"].Select4(false, null, false); a.FixComponent();
  Concentric("J1", Cyl("base", Y, 0, 0, 80), Cyl("turret", Y, 0, 0, 70)); Coplanar("J1 plane", "base", "turret", Y);
  Concentric("J2", Cyl("turret", Z, 60, 200, 10), Cyl("upper_arm", Z, 0, 0, 10)); Coplanar("J2 plane", "turret", "upper_arm", Z);
  Concentric("J3", Cyl("upper_arm", Z, 250, 0, 10), Cyl("elbow", Z, 0, 0, 10)); Coplanar("J3 plane", "upper_arm", "elbow", Z);
  Concentric("J4", Cyl("elbow", X, 40, 0, 10), Cyl("forearm", X, 0, 0, 10)); Coplanar("J4 plane", "elbow", "forearm", X);
  Concentric("J5", Cyl("forearm", Z, 220, 0, 8), Cyl("wrist", Z, 0, 0, 8)); Coplanar("J5 plane", "forearm", "wrist", Z);
  Concentric("J6", Cyl("wrist", X, 0, 0, 20), Cyl("flange", X, 0, 0, 25)); Coplanar("J6 plane", "wrist", "flange", X);
  foreach (string s in new[] { "m1", "m2" }) Lock("turret", s);
  Lock("upper_arm", "m3"); Lock("elbow", "m4"); Lock("forearm", "m5"); Lock("wrist", "m6"); Lock("flange", "gripper");
  m.ForceRebuild3(false);
  R.AppendLine("zero-pose deviation after mates/rebuild = " + Pose(new double[6], true).ToString("e3") + " m");
  R.AppendLine("WhatsWrongCount = " + m.Extension.GetWhatsWrongCount());
  int e2 = 0, w2 = 0;
  if (!m.Extension.SaveAs3(asmPath, 0, 1, null, null, ref e2, ref w2) || e2 != 0) throw new Exception("assembly save failed e=" + e2);
  R.AppendLine("saved robot6.SLDASM warnings=" + w2);
  foreach (var d in opened) sw.CloseDoc(d.GetTitle());
  return R.ToString();
 }
 // ---------- poses, interference, views ----------
 static readonly string[] poseNames = { "zero", "grasp", "place", "demo", "q2min_q3max", "q2min_q3min", "q2max_q3max", "q2max_q3min", "q2up_q3min", "q5max", "q5min", "q4_90_q5_90", "q2_120_q3_m30" };
 static readonly double[][] poseQ = {
  new double[]{0,0,0,0,0,0}, new[]{26.5651,59.8132,-118.0895,0,-31.7237,26.5651}, new[]{-38.6598,62.2554,-122.5463,0,-29.7091,-128.6598},
  new double[]{30,60,-100,0,-40,0}, new double[]{0,-45,0,0,0,0}, new double[]{0,-45,-150,0,0,0}, new double[]{0,150,0,0,0,0},
  new double[]{0,150,-150,0,0,0}, new double[]{0,90,-150,0,0,0}, new double[]{0,45,-90,0,120,0}, new double[]{0,45,-90,0,-120,0},
  new double[]{0,45,-90,90,90,0}, new double[]{0,120,-30,0,0,0} };
 public static string Check(string dir, string what) {
  Connect(); R = new StringBuilder();
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  m = (IModelDoc2)sw.GetOpenDocumentByName(asmPath);
  if (m == null) { int e = 0, w = 0; m = (IModelDoc2)sw.OpenDoc6(asmPath, (int)swDocumentTypes_e.swDocASSEMBLY, 1, "", ref e, ref w); if (m == null) throw new Exception("open asm failed " + e); }
  int ae = 0; sw.ActivateDoc3(m.GetTitle(), false, 0, ref ae);
  a = (IAssemblyDoc)m; C.Clear();
  foreach (object o in (object[])a.GetComponents(true)) { var c = (IComponent2)o; string n = c.Name2; C[n.Substring(0, n.LastIndexOf('-'))] = c; }
  using (var csv = new StreamWriter(Path.Combine(dir, "interference_" + what + ".csv"), false, new UTF8Encoding(true))) {
   csv.WriteLine("pose,q_deg,pose_deviation_m,n_interferences,pairs_volume_mm3");
   for (int i = 0; i < poseNames.Length; i++) {
    if (what != "all" && what != poseNames[i]) continue;
    double dev = Pose(poseQ[i], true);
    var idm = a.InterferenceDetectionManager;
    idm.TreatCoincidenceAsInterference = false; idm.TreatSubAssembliesAsComponents = true; idm.IncludeMultibodyPartInterferences = false;
    object[] ifs = (object[])idm.GetInterferences(); var sb = new StringBuilder(); int n = ifs == null ? 0 : ifs.Length;
    for (int k = 0; k < n; k++) {
     IInterference it = (IInterference)ifs[k]; var names = new List<string>();
     foreach (object co in (object[])it.Components) names.Add(((IComponent2)co).Name2);
     sb.Append(string.Join("+", names) + ":" + (it.Volume * 1e9).ToString("0.###") + " ");
    }
    idm.Done();
    csv.WriteLine(poseNames[i] + ",\"" + string.Join(" ", Array.ConvertAll(poseQ[i], v => v.ToString("0.####"))) + "\"," + dev.ToString("e3") + "," + n + ",\"" + sb.ToString().Trim() + "\"");
    R.AppendLine(poseNames[i] + " dev=" + dev.ToString("e3") + " interferences=" + n + " " + sb.ToString().Trim());
    if (poseNames[i] == "zero" || poseNames[i] == "demo" || poseNames[i] == "grasp") Views(dir, poseNames[i]);
   }
  }
  R.AppendLine("restore zero dev=" + Pose(new double[6], true).ToString("e3"));
  int se = 0, swn = 0; m.Extension.SaveAs3(asmPath, 0, 1, null, null, ref se, ref swn);
  R.AppendLine("saved at zero pose e=" + se);
  return R.ToString();
 }
 // lowest world Y of a component's solid bodies: exact extreme point in the part frame, mapped by Transform2
 static double MinY(IComponent2 c) {
  double[] t = (double[])c.Transform2.ArrayData; double y = double.MaxValue;
  foreach (object bo in (object[])((IPartDoc)c.GetModelDoc2()).GetBodies2((int)swBodyType_e.swSolidBody, true)) {
   double ex, ey, ez;
   if (!((IBody2)bo).GetExtremePoint(-t[1], -t[4], -t[7], out ex, out ey, out ez)) throw new Exception("GetExtremePoint failed " + c.Name2);
   y = Math.Min(y, ex * t[1] + ey * t[4] + ez * t[7] + t[10]);
  }
  return y;
 }
 // SPEC 5b soft-limit re-check: poses from a CSV (pose,q1..q6 deg,...), interference plus lowest moving-part Y
 public static string CheckList(string dir, string csvPath, string tag) {
  Connect(); R = new StringBuilder();
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  m = (IModelDoc2)sw.GetOpenDocumentByName(asmPath);
  if (m == null) { int e = 0, w = 0; m = (IModelDoc2)sw.OpenDoc6(asmPath, (int)swDocumentTypes_e.swDocASSEMBLY, 1, "", ref e, ref w); if (m == null) throw new Exception("open asm failed " + e); }
  int ae = 0; sw.ActivateDoc3(m.GetTitle(), false, 0, ref ae);
  a = (IAssemblyDoc)m; C.Clear();
  foreach (object o in (object[])a.GetComponents(true)) { var c = (IComponent2)o; string n = c.Name2; C[n.Substring(0, n.LastIndexOf('-'))] = c; }
  string[] lines = File.ReadAllLines(csvPath); int nPose = 0, nHit = 0; double worstY = double.MaxValue; string worstAt = "";
  using (var csv = new StreamWriter(Path.Combine(dir, "interference_" + tag + ".csv"), false, new UTF8Encoding(true))) {
   csv.WriteLine("pose,q_deg,pose_deviation_m,n_interferences,pairs_volume_mm3,min_moving_y_mm,lowest_part");
   for (int i = 1; i < lines.Length; i++) {
    if (lines[i].Trim().Length == 0) continue;
    string[] s = lines[i].Split(','); var q = new double[6];
    for (int k = 0; k < 6; k++) q[k] = double.Parse(s[1 + k], System.Globalization.CultureInfo.InvariantCulture);
    double dev = Pose(q, true);
    var idm = a.InterferenceDetectionManager;
    idm.TreatCoincidenceAsInterference = false; idm.TreatSubAssembliesAsComponents = true; idm.IncludeMultibodyPartInterferences = false;
    object[] ifs = (object[])idm.GetInterferences(); var sb = new StringBuilder(); int n = ifs == null ? 0 : ifs.Length;
    for (int k = 0; k < n; k++) {
     IInterference it = (IInterference)ifs[k]; var names = new List<string>();
     foreach (object co in (object[])it.Components) names.Add(((IComponent2)co).Name2);
     sb.Append(string.Join("+", names) + ":" + (it.Volume * 1e9).ToString("0.###") + " ");
    }
    idm.Done();
    double ylow = double.MaxValue; string plow = "";
    foreach (var p in parts) { if (p[0] == "base") continue; double y = MinY(C[p[0]]); if (y < ylow) { ylow = y; plow = p[0]; } }
    nPose++; if (n > 0) nHit++; if (ylow < worstY) { worstY = ylow; worstAt = s[0] + " (" + plow + ")"; }
    csv.WriteLine(s[0] + ",\"" + string.Join(" ", Array.ConvertAll(q, v => v.ToString("0.####"))) + "\"," + dev.ToString("e3") + "," + n + ",\"" + sb.ToString().Trim() + "\"," + (ylow / MM).ToString("0.###") + "," + plow);
    R.AppendLine(s[0] + " dev=" + dev.ToString("e3") + " interferences=" + n + " " + sb.ToString().Trim() + " minY=" + (ylow / MM).ToString("0.###") + "mm(" + plow + ")");
   }
  }
  R.AppendLine("poses=" + nPose + " with interference=" + nHit + " lowest moving part Y=" + (worstY / MM).ToString("0.###") + " mm at " + worstAt);
  R.AppendLine("restore zero dev=" + Pose(new double[6], true).ToString("e3"));
  int se = 0, swn = 0; m.Extension.SaveAs3(asmPath, 0, 1, null, null, ref se, ref swn);
  R.AppendLine("saved at zero pose e=" + se);
  return R.ToString();
 }
 // ---------- fast self-collision check with temporary bodies (no component moves, no rebuild) ----------
 // Arm parts from the upper arm outwards; every pair on different rigid bodies (different frame keys) is
 // intersected (SWBODYINTERSECT on transformed copies) after a world bounding-box prefilter. Validated
 // against InterferenceDetectionManager on the poses of interference_all.csv / interference_softlimit.csv.
 static readonly string[] armParts = { "upper_arm", "m3", "elbow", "m4", "forearm", "m5", "wrist", "m6", "flange", "gripper" };   // SPEC v3.0 parts
 public static string BodyScan(string dir, string csvPath, string tag) {
  Connect(); R = new StringBuilder();
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  m = (IModelDoc2)sw.GetOpenDocumentByName(asmPath);
  if (m == null) { int e = 0, w = 0; m = (IModelDoc2)sw.OpenDoc6(asmPath, (int)swDocumentTypes_e.swDocASSEMBLY, 1, "", ref e, ref w); if (m == null) throw new Exception("open asm failed " + e); }
  a = (IAssemblyDoc)m; C.Clear();
  foreach (object o in (object[])a.GetComponents(true)) { var c = (IComponent2)o; string n = c.Name2; C[n.Substring(0, n.LastIndexOf('-'))] = c; }
  var key = new Dictionary<string, string>(); foreach (var p in parts) key[p[0]] = p[1];
  var src = new Dictionary<string, List<IBody2>>();
  foreach (string pn in armParts) {
   src[pn] = new List<IBody2>();
   foreach (object bo in (object[])((IPartDoc)C[pn].GetModelDoc2()).GetBodies2((int)swBodyType_e.swSolidBody, true)) src[pn].Add((IBody2)((IBody2)bo).Copy());
  }
  string[] lines = File.ReadAllLines(csvPath); int nPose = 0, nHit = 0; var t0 = DateTime.Now;
  using (var csv = new StreamWriter(Path.Combine(dir, "bodyscan_" + tag + ".csv"), false, new UTF8Encoding(true))) {
   csv.WriteLine("pose,q1_deg,q2_deg,q3_deg,q4_deg,q5_deg,q6_deg,n_pairs,total_mm3,pairs_volume_mm3,boolean_errors");
   for (int i = 1; i < lines.Length; i++) {
    if (lines[i].Trim().Length == 0) continue;
    string[] s = lines[i].Split(','); var q = new double[6];
    for (int k = 0; k < 6; k++) q[k] = double.Parse(s[1 + k], System.Globalization.CultureInfo.InvariantCulture);
    var F = Frames(q); var tb = new Dictionary<string, List<IBody2>>(); var box = new Dictionary<string, double[]>();
    foreach (string pn in armParts) {
     var f = F[key[pn]]; tb[pn] = new List<IBody2>(); double[] bb = { 1e9, 1e9, 1e9, -1e9, -1e9, -1e9 };
     foreach (IBody2 b0 in src[pn]) {
      IBody2 b = (IBody2)b0.Copy(); if (!b.ApplyTransform(Tf(f.Item1, f.Item2))) throw new Exception("ApplyTransform failed " + pn);
      double[] x = (double[])b.GetBodyBox(); for (int k = 0; k < 3; k++) { bb[k] = Math.Min(bb[k], x[k]); bb[3 + k] = Math.Max(bb[3 + k], x[3 + k]); }
      tb[pn].Add(b);
     }
     box[pn] = bb;
    }
    var sb = new StringBuilder(); var errs = new StringBuilder(); int np = 0; double tot = 0;
    for (int u = 0; u < armParts.Length; u++) for (int v = u + 1; v < armParts.Length; v++) {
     string pu = armParts[u], pv = armParts[v]; if (key[pu] == key[pv]) continue;
     double[] A = box[pu], B = box[pv]; bool ov = true;
     for (int k = 0; k < 3; k++) if (A[k] > B[3 + k] || B[k] > A[3 + k]) ov = false;
     if (!ov) continue;
     double vol = 0;
     foreach (IBody2 bu in tb[pu]) foreach (IBody2 bv in tb[pv]) {
      int err; IBody2 cu = (IBody2)bu.Copy(), cv = (IBody2)bv.Copy();
      object res = cu.Operations2((int)swBodyOperationType_e.SWBODYINTERSECT, cv, out err);
      if (err != 0) errs.Append(pu + "+" + pv + ":" + err + " ");
      if (res != null) foreach (object r in (object[])res) { vol += ((double[])((IBody2)r).GetMassProperties(1.0))[3]; Marshal.ReleaseComObject(r); }
      Marshal.ReleaseComObject(cu); Marshal.ReleaseComObject(cv);
     }
     if (vol > 0) { np++; tot += vol * 1e9; sb.Append(pu + "+" + pv + ":" + (vol * 1e9).ToString("0.###") + " "); }
    }
    nPose++; if (np > 0) nHit++;
    csv.WriteLine(s[0] + "," + string.Join(",", Array.ConvertAll(q, x => x.ToString("0.####", System.Globalization.CultureInfo.InvariantCulture))) + "," + np + "," + tot.ToString("0.###", System.Globalization.CultureInfo.InvariantCulture) + ",\"" + sb.ToString().Trim() + "\",\"" + errs.ToString().Trim() + "\"");
    // release this pose's temporary bodies (the first v6 verify scan stopped at pose 3663 with SolidWorks at 21.6 GB)
    foreach (var lst in tb.Values) foreach (IBody2 b in lst) Marshal.ReleaseComObject(b);
    if (nPose % 25 == 0) { csv.Flush(); GC.Collect(); GC.WaitForPendingFinalizers(); }
   }
  }
  R.AppendLine("bodyscan " + tag + ": poses=" + nPose + " with self-interference=" + nHit + " time=" + (DateTime.Now - t0).TotalSeconds.ToString("0.0") + " s; save flag=" + m.GetSaveFlag());
  return R.ToString();
 }
 // graphics-only section through the arm plane (assembly plane normal Z at 0): shows ring gear, bearings, shafts
 public static string Section(string dir) {
  Connect(); R = new StringBuilder();
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  m = (IModelDoc2)sw.GetOpenDocumentByName(asmPath);
  if (m == null) { int e = 0, w = 0; m = (IModelDoc2)sw.OpenDoc6(asmPath, (int)swDocumentTypes_e.swDocASSEMBLY, 1, "", ref e, ref w); }
  int ae = 0; sw.ActivateDoc3(m.GetTitle(), false, 0, ref ae);
  IFeature f = (IFeature)m.FirstFeature(); IRefPlane pl = null;
  while (f != null) {
   if (f.GetTypeName2() == "RefPlane") {
    double[] t = (double[])((IRefPlane)f.GetSpecificFeature2()).Transform.ArrayData;
    if (Math.Abs(Math.Abs(t[8]) - 1) < 1e-9 && Math.Abs(t[11]) < 1e-12) { pl = (IRefPlane)f.GetSpecificFeature2(); break; }
   }
   f = (IFeature)f.GetNextFeature();
  }
  if (pl == null) throw new Exception("assembly Z plane not found");
  IModelViewManager mvm = m.ModelViewManager; SectionViewData d = mvm.CreateSectionViewData();
  d.FirstPlane = pl; d.FirstOffset = 0; d.ShowSectionCap = true; d.GraphicsOnlySection = true;
  bool ok = mvm.CreateSectionView(d); R.AppendLine("CreateSectionView=" + ok);
  m.Extension.SetUserPreferenceToggle((int)swUserPreferenceToggle_e.swViewDisplayHideAllTypes, 0, true);
  foreach (string v in new[] { "front=1", "iso=7" }) {
   string[] kv = v.Split('='); m.ShowNamedView2("", int.Parse(kv[1])); m.ViewZoomtofit2(); m.GraphicsRedraw2();
   string p = Path.Combine(dir, "views", "robot6_section_z0_" + kv[0] + ".png"); int e = 0, w = 0;
   bool s = m.Extension.SaveAs3(p, 0, 1 | 2, null, null, ref e, ref w);
   R.AppendLine("section view " + kv[0] + " saved=" + s + " bytes=" + (File.Exists(p) ? new FileInfo(p).Length : 0));
  }
  R.AppendLine("RemoveSectionView=" + mvm.RemoveSectionView());
  R.AppendLine("save flag after graphics-only section = " + m.GetSaveFlag());
  return R.ToString();
 }
 // presentation renders: document scene, RealView, perspective, shaded without edges; poses from the 3c list plus a
 // showcase pose (its interference is checked and reported); images to views_render\; the assembly is saved at zero pose
 public static string Render(string dir, string scene, string tag) {
  Connect(); R = new StringBuilder();
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  m = (IModelDoc2)sw.GetOpenDocumentByName(asmPath);
  if (m == null) { int e = 0, w = 0; m = (IModelDoc2)sw.OpenDoc6(asmPath, (int)swDocumentTypes_e.swDocASSEMBLY, 1, "", ref e, ref w); if (m == null) throw new Exception("open asm failed " + e); }
  int ae = 0; sw.ActivateDoc3(m.GetTitle(), false, 0, ref ae);
  a = (IAssemblyDoc)m; C.Clear();
  foreach (object o in (object[])a.GetComponents(true)) { var c = (IComponent2)o; string n = c.Name2; C[n.Substring(0, n.LastIndexOf('-'))] = c; }
  string scenePath = Path.Combine(@"C:\SW2025\SW\SOLIDWORKS\data\graphics\scenes", scene);
  if (!File.Exists(scenePath)) throw new Exception("scene not found " + scenePath);
  R.AppendLine("InsertScene(" + scene + ") = " + m.Extension.InsertScene(scenePath));
  m.ClearSelection2(true);
  m.Extension.SetUserPreferenceToggle((int)swUserPreferenceToggle_e.swViewDisplayHideAllTypes, 0, true);
  var v = (IModelView)m.ActiveView; v.DisplayMode = (int)swViewDisplayMode_e.swViewDisplayMode_Shaded;
  if (!v.HasPerspective()) v.AddPerspective();
  m.Extension.ViewDisplayRealView = true;
  R.AppendLine("display mode=" + v.DisplayMode + " perspective=" + v.HasPerspective() + " RealView=" + m.Extension.ViewDisplayRealView);
  string outDir = Path.Combine(dir, "views_render"); Directory.CreateDirectory(outDir);
  var shots = new List<Tuple<string, double[], string[]>> {
   Tuple.Create("showcase", new double[] { -30, 70, -80, 0, -60, 0 }, new[] { "iso=7", "trimetric=8", "dimetric=9", "front=1" }),
   Tuple.Create("demo", poseQ[3], new[] { "iso=7", "trimetric=8" }),
   Tuple.Create("grasp", poseQ[1], new[] { "iso=7" }),
   Tuple.Create("zero", poseQ[0], new[] { "iso=7", "front=1" }) };
  foreach (var s in shots) {
   double dev = Pose(s.Item2, true);
   var idm = a.InterferenceDetectionManager;
   idm.TreatCoincidenceAsInterference = false; idm.TreatSubAssembliesAsComponents = true; idm.IncludeMultibodyPartInterferences = false;
   object[] ifs = (object[])idm.GetInterferences(); int n = ifs == null ? 0 : ifs.Length; idm.Done();
   R.AppendLine(s.Item1 + " q=[" + string.Join(" ", s.Item2) + "] dev=" + dev.ToString("e3") + " interferences=" + n);
   foreach (string vw in s.Item3) {
    string[] kv = vw.Split('='); m.ShowNamedView2("", int.Parse(kv[1])); FrameRobot(); m.GraphicsRedraw2();
    string p = Path.Combine(outDir, tag + "_" + s.Item1 + "_" + kv[0] + ".png"); int e = 0, w = 0;
    bool ok = m.Extension.SaveAs3(p, 0, 1 | 2, null, null, ref e, ref w);
    R.AppendLine("  render " + Path.GetFileName(p) + " saved=" + ok + " bytes=" + (File.Exists(p) ? new FileInfo(p).Length : 0));
   }
  }
  R.AppendLine("restore zero dev=" + Pose(new double[6], true).ToString("e3"));
  m.ShowNamedView2("", 7); m.ViewZoomtofit2();
  int se = 0, swn = 0; m.Extension.SaveAs3(asmPath, 0, 1, null, null, ref se, ref swn);
  R.AppendLine("saved at zero pose with the scene e=" + se);
  return R.ToString();
 }
 // GLB export of the posed assembly for the Blender renders (render\blender_render.py); the pose is checked with the
 // interference manager first; the assembly is restored and saved at zero pose
 // Read-only GLB of the assembly as saved (interactive web page): no posing, no save. Refuses if the assembly is not
 // at the SPEC zero pose or if it is already open with unsaved changes; closes it afterwards only if this call opened it.
 public static string ExportGlbAsSaved(string dir, string outPath) {
  Connect(); R = new StringBuilder();
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  var open = (IModelDoc2)sw.GetOpenDocumentByName(asmPath); bool opened = open == null;
  if (open != null && open.GetSaveFlag()) throw new Exception("robot6.SLDASM is open with unsaved changes");
  m = open;
  if (m == null) { int e0 = 0, w0 = 0; m = (IModelDoc2)sw.OpenDoc6(asmPath, (int)swDocumentTypes_e.swDocASSEMBLY, 1, "", ref e0, ref w0); if (m == null) throw new Exception("open asm failed " + e0); }
  int ae = 0; sw.ActivateDoc3(m.GetTitle(), false, 0, ref ae);
  double dev = ZeroPoseDeviation((IAssemblyDoc)m);
  R.AppendLine("robot6.SLDASM as saved: zero-pose deviation " + dev.ToString("e3") + " m");
  if (dev > 1e-9) throw new Exception("assembly is not at the zero pose, not exported");
  int e = 0, w = 0; bool ok = m.Extension.SaveAs3(outPath, 0, 1 | 2, null, null, ref e, ref w);
  R.AppendLine("glb " + outPath + " saved=" + ok + " e=" + e + " bytes=" + (File.Exists(outPath) ? new FileInfo(outPath).Length : 0) + " save flag " + m.GetSaveFlag());
  if (!ok || e != 0) throw new Exception("GLB export failed e=" + e);
  if (opened) { sw.CloseDoc(m.GetPathName()); R.AppendLine("closed (opened by this call, not saved)"); }
  return R.ToString();
 }
 // Web page geometry: a new, never saved assembly with every listed part at the assembly origin (identity transform, no
 // mates), exported as one GLB, so each part is its own node in its body frame. Part paths are relative to dir.
 // Part documents opened by this call are closed again; nothing is saved.
 public static string ExportWebGlb(string dir, string list, string outPath) {
  Connect(); R = new StringBuilder(); var opened = new List<IModelDoc2>(); string[] names = list.Split(',');
  foreach (string n in names) {
   string p = Path.GetFullPath(Path.Combine(dir, n + ".SLDPRT"));
   var o = (IModelDoc2)sw.GetOpenDocumentByName(p);
   if (o != null && o.GetSaveFlag()) throw new Exception(n + " is open with unsaved changes");
   if (o == null) { int e0 = 0, w0 = 0; o = (IModelDoc2)sw.OpenDoc6(p, (int)swDocumentTypes_e.swDocPART, 1, "", ref e0, ref w0); if (o == null) throw new Exception("open failed " + n + " e=" + e0); opened.Add(o); }
  }
  var nm = (IModelDoc2)sw.NewDocument(sw.GetUserPreferenceStringValue((int)swUserPreferenceStringValue_e.swDefaultTemplateAssembly), 0, 0, 0);
  if (nm == null) throw new Exception("assembly template failed");
  var na = (IAssemblyDoc)nm; mu = (IMathUtility)sw.GetMathUtility();
  var id = (MathTransform)mu.CreateTransform(new double[] { 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0 });
  foreach (string n in names) {
   var c = na.AddComponent5(Path.GetFullPath(Path.Combine(dir, n + ".SLDPRT")), 0, "", false, "", 0, 0, 0);
   if (c == null) throw new Exception("AddComponent5 failed " + n);
   c.Transform2 = id; var t = (double[])((MathTransform)c.Transform2).ArrayData;
   R.AppendLine(n + ": translation " + string.Join(" ", new[] { t[9], t[10], t[11] }));
  }
  nm.EditRebuild3();
  int e = 0, w = 0; bool ok = nm.Extension.SaveAs3(outPath, 0, 1 | 2, null, null, ref e, ref w);
  System.Threading.Thread.Sleep(3000);
  R.AppendLine("glb " + outPath + " saved=" + ok + " e=" + e + " bytes=" + (File.Exists(outPath) ? new FileInfo(outPath).Length : 0));
  sw.CloseDoc(nm.GetTitle()); foreach (var d in opened) sw.CloseDoc(d.GetPathName());
  R.AppendLine("temporary assembly closed without saving; " + opened.Count + " part documents opened by this call closed");
  if (!ok || e != 0) throw new Exception("GLB export failed e=" + e);
  return R.ToString();
 }
 // Read-only GLB of single parts (web page: the moving demo gripper parts). Opens, exports, closes without saving;
 // a part that is already open with unsaved changes is refused.
 public static string ExportPartsGlb(string partDir, string list, string outDir) {
  Connect(); R = new StringBuilder(); Directory.CreateDirectory(outDir);
  foreach (string n in list.Split(',')) {
   string p = Path.Combine(partDir, n + ".SLDPRT");
   var open = (IModelDoc2)sw.GetOpenDocumentByName(p);
   if (open != null && open.GetSaveFlag()) throw new Exception(n + " is open with unsaved changes");
   int e0 = 0, w0 = 0; var d = open ?? (IModelDoc2)sw.OpenDoc6(p, (int)swDocumentTypes_e.swDocPART, 1, "", ref e0, ref w0);
   if (d == null) throw new Exception("open failed " + n + " e=" + e0);
   if (open != null && !open.Visible) throw new Exception(n + " is loaded inside an open assembly; close the assembly first");
   int ae = 0; sw.ActivateDoc3(d.GetTitle(), false, 0, ref ae);   // the GLB export writes the active document
   string o = Path.Combine(outDir, n + ".glb"); int e = 0, w = 0;
   bool ok = d.Extension.SaveAs3(o, 0, 1 | 2, null, null, ref e, ref w);
   R.AppendLine(n + ": glb saved=" + ok + " e=" + e + " bytes=" + (File.Exists(o) ? new FileInfo(o).Length : 0));
   if (!ok || e != 0) throw new Exception("GLB export failed for " + n);
   if (open == null) sw.CloseDoc(d.GetPathName());
  }
  return R.ToString();
 }
 public static string ExportGlb(string dir, string tag, string qText) {
  Connect(); R = new StringBuilder();
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  m = (IModelDoc2)sw.GetOpenDocumentByName(asmPath);
  if (m == null) { int e0 = 0, w0 = 0; m = (IModelDoc2)sw.OpenDoc6(asmPath, (int)swDocumentTypes_e.swDocASSEMBLY, 1, "", ref e0, ref w0); if (m == null) throw new Exception("open asm failed " + e0); }
  int ae = 0; sw.ActivateDoc3(m.GetTitle(), false, 0, ref ae);
  a = (IAssemblyDoc)m; C.Clear();
  foreach (object o in (object[])a.GetComponents(true)) { var c = (IComponent2)o; string n = c.Name2; C[n.Substring(0, n.LastIndexOf('-'))] = c; }
  double[] q = Array.ConvertAll(qText.Split(new[] { ' ', ',' }, StringSplitOptions.RemoveEmptyEntries), x => double.Parse(x, System.Globalization.CultureInfo.InvariantCulture));
  if (q.Length != 6) throw new Exception("need 6 joint angles, got " + q.Length);
  double dev = Pose(q, true);
  var idm = a.InterferenceDetectionManager;
  idm.TreatCoincidenceAsInterference = false; idm.TreatSubAssembliesAsComponents = true; idm.IncludeMultibodyPartInterferences = false;
  object[] ifs = (object[])idm.GetInterferences(); int ni = ifs == null ? 0 : ifs.Length; idm.Done();
  R.AppendLine(tag + " q=[" + string.Join(" ", q) + "] dev=" + dev.ToString("e3") + " interferences=" + ni);
  if (ni > 0) throw new Exception("pose " + tag + " has " + ni + " interferences, not exported");
  string outDir = Path.Combine(dir, "render", "glb"); Directory.CreateDirectory(outDir);
  string p = Path.Combine(outDir, tag + ".glb"); int e = 0, w = 0;
  bool ok = m.Extension.SaveAs3(p, 0, 1 | 2, null, null, ref e, ref w);
  R.AppendLine("glb " + p + " saved=" + ok + " e=" + e + " bytes=" + (File.Exists(p) ? new FileInfo(p).Length : 0));
  if (!ok || e != 0) throw new Exception("GLB export failed e=" + e);
  R.AppendLine("restore zero dev=" + Pose(new double[6], true).ToString("e3"));
  int se = 0, swn = 0; m.Extension.SaveAs3(asmPath, 0, 1, null, null, ref se, ref swn);
  R.AppendLine("saved at zero pose e=" + se);
  return R.ToString();
 }
 // zoom to the union of the component boxes (zoom-to-fit with a scene and perspective leaves the robot small)
 static void FrameRobot() {
  double[] u = { 1e9, 1e9, 1e9, -1e9, -1e9, -1e9 };
  foreach (var c in C.Values) { double[] b = (double[])c.GetBox(false, false); for (int k = 0; k < 3; k++) { u[k] = Math.Min(u[k], b[k]); u[3 + k] = Math.Max(u[3 + k], b[3 + k]); } }
  m.ViewZoomTo2(u[0], u[1], u[2], u[3], u[4], u[5]);
  ((IModelView)m.ActiveView).ZoomByFactor(0.92);
 }
 static void Views(string dir, string tag) {
  m.ClearSelection2(true);
  m.Extension.SetUserPreferenceToggle((int)swUserPreferenceToggle_e.swViewDisplayHideAllTypes, 0, true);
  ((IModelView)m.ActiveView).DisplayMode = (int)swViewDisplayMode_e.swViewDisplayMode_ShadedWithEdges;
  var views = tag == "zero" ? new[] { "iso=7", "front=1", "right=4", "top=5" } : new[] { "iso=7", "front=1" };
  foreach (string v in views) {
   string[] kv = v.Split('='); m.ShowNamedView2("", int.Parse(kv[1])); m.ViewZoomtofit2(); m.GraphicsRedraw2();
   string p = Path.Combine(dir, "views", "robot6_" + tag + "_" + kv[0] + ".png"); Directory.CreateDirectory(Path.GetDirectoryName(p));
   int e = 0, w = 0; bool ok = m.Extension.SaveAs3(p, 0, 1 | 2, null, null, ref e, ref w);
   R.AppendLine("view " + tag + "_" + kv[0] + " saved=" + ok + " bytes=" + (File.Exists(p) ? new FileInfo(p).Length : 0));
  }
 }
}
