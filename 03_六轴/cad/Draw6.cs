using System;
using System.IO;
using System.Text;
using System.Linq;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using SolidWorks.Interop.sldworks;
using SolidWorks.Interop.swconst;
// 3f: GB engineering drawings (first-angle) of robot6.SLDASM and the main structural parts. Every dimension is placed by
// SolidWorks on model edges; its measured value is compared with the SPEC/CAD value it must show (drawings\drawings_report.txt).
public static class Draw6 {
 static ISldWorks sw; static IMathUtility mu; static IModelDoc2 d; static IDrawingDoc dd; static StringBuilder R; static int fails, nDims;
 const double MM = 0.001; const int X = 0, Y = 1, Z = 2;
 const string Tpl = @"C:\ProgramData\SOLIDWORKS\SOLIDWORKS 2025\templates\";
 const string BomTpl = @"C:\SW2025\SW\SOLIDWORKS\lang\chinese-simplified\gb-bom-material.sldbomtbt";
 static readonly Dictionary<string, string> Names = new Dictionary<string, string> {
  {"base","底座"}, {"turret","转台"}, {"m1","J1 电机"}, {"m2","J2 一体化关节模组"}, {"upper_arm","大臂"}, {"m3","J3 一体化关节模组"},
  {"elbow","肘座"}, {"m4","J4 电机"}, {"forearm","小臂"}, {"m5","J5 一体化关节模组"}, {"wrist","腕部壳体"}, {"m6","J6 电机"},
  {"flange","工具法兰"}, {"gripper","连杆平行夹爪"} };
 static readonly string[] Order = { "base", "turret", "m1", "m2", "upper_arm", "m3", "elbow", "m4", "forearm", "m5", "wrist", "m6", "flange", "gripper" };
 static string Code(string key) { return "R6-" + (Array.IndexOf(Order, key) + 1).ToString("00"); }   // R6-00 is the assembly
 const int Sheets = 4;

 // ---------- visible model edges of a drawing view, in the view's model space (assembly or part), mm ----------
 class Ed { public IEdge E; public string Comp; public bool Circle; public double[] C, Ax, P0, P1, Dir; public double R; }
 static double[] Xf(double[] t, double[] p, bool dir) {
  if (t == null) return new[] { p[0] / MM, p[1] / MM, p[2] / MM };
  var r = new double[3];
  for (int j = 0; j < 3; j++) r[j] = p[0] * t[j] + p[1] * t[3 + j] + p[2] * t[6 + j] + (dir ? 0 : t[9 + j]);
  return dir ? r : new[] { r[0] / MM, r[1] / MM, r[2] / MM };
 }
 static Dictionary<string, IComponent2> AsmComps = new Dictionary<string, IComponent2>();
 static List<Ed> Edges(IView v, bool asm) {
  var L = new List<Ed>();
  object[] comps = asm ? (object[])v.GetVisibleComponents() : new object[] { null };
  if (comps == null) throw new Exception("view " + v.Name + ": no visible components");
  foreach (object co in comps) {
   double[] t = null; string name = null;
   if (co != null) {   // the view's components carry no transform; take it from the assembly component of the same name
    var c = (IComponent2)co; name = c.Name2; name = name.Substring(name.LastIndexOf('/') + 1);
    IComponent2 ac; if (!AsmComps.TryGetValue(name, out ac)) throw new Exception("view component " + c.Name2 + " not in the assembly");
    t = (double[])ac.Transform2.ArrayData; name = name.Substring(0, name.LastIndexOf('-'));
   }
   object[] ents = (object[])v.GetVisibleEntities2((Component2)co, (int)swViewEntityType_e.swViewEntityType_Edge);
   if (ents == null) continue;
   foreach (object o in ents) {
    var e = (IEdge)o; var cv = (ICurve)e.GetCurve(); if (cv == null) continue; var ed = new Ed { E = e, Comp = name };
    if (cv.IsCircle()) {
     var p = (double[])cv.CircleParams; ed.Circle = true; ed.R = p[6] / MM;
     ed.C = Xf(t, new[] { p[0], p[1], p[2] }, false); ed.Ax = t == null ? new[] { p[3], p[4], p[5] } : Xf(t, new[] { p[3], p[4], p[5] }, true);
    } else if (cv.IsLine()) {
     var sv = (IVertex)e.GetStartVertex(); var ev = (IVertex)e.GetEndVertex(); if (sv == null || ev == null) continue;
     ed.P0 = Xf(t, (double[])sv.GetPoint(), false); ed.P1 = Xf(t, (double[])ev.GetPoint(), false);
     double l = Math.Sqrt(Enumerable.Range(0, 3).Sum(k => Math.Pow(ed.P1[k] - ed.P0[k], 2))); if (l < 1e-6) continue;
     ed.Dir = Enumerable.Range(0, 3).Select(k => (ed.P1[k] - ed.P0[k]) / l).ToArray();
    } else continue;
    L.Add(ed);
   }
  }
  return L;
 }
 static bool Nr(double a, double b) { return Math.Abs(a - b) < 1e-3; }   // mm
 // circle about 'axis' whose centre matches the given coordinates (NaN = any) and radius (<= 0 = largest)
 static Ed Circ(List<Ed> L, string comp, int axis, double x, double y, double z, double r) {
  double[] c = { x, y, z };
  var q = L.Where(e => e.Circle && (comp == null || e.Comp == comp) && Math.Abs(e.Ax[axis]) > 0.9999 &&
                       Enumerable.Range(0, 3).All(k => double.IsNaN(c[k]) || Nr(e.C[k], c[k])) && (r <= 0 || Nr(e.R, r)));
  return q.OrderByDescending(e => e.R).FirstOrDefault();
 }
 // straight edge along 'axis' satisfying f
 static Ed Line(List<Ed> L, string comp, int axis, Func<Ed, bool> f) {
  return L.FirstOrDefault(e => !e.Circle && (comp == null || e.Comp == comp) && Math.Abs(e.Dir[axis]) > 0.9999 && f(e));
 }
 // sheet position (m) of a model point (mm)
 static double[] S(IView v, double[] p) {
  var mp = (MathPoint)((MathPoint)mu.CreatePoint(new[] { p[0] * MM, p[1] * MM, p[2] * MM })).MultiplyTransform(v.ModelToViewTransform);
  var a = (double[])mp.ArrayData; return new[] { a[0], a[1] };
 }
 static double[] Pt(Ed e) { return e.Circle ? e.C : new[] { (e.P0[0] + e.P1[0]) / 2, (e.P0[1] + e.P1[1]) / 2, (e.P0[2] + e.P1[2]) / 2 }; }
 static double[] Out(IView v) { return (double[])v.GetOutline(); }

 // kind: H horizontal, V vertical, D diameter, A aligned; arc conditions 0 none, 1 centre, 2 min, 3 max; text position in sheet m
 static void Dim(IView v, string label, char kind, double exp, Ed e1, Ed e2, double tx, double ty, int arc1 = 0, int arc2 = 0, string prefix = null) {
  nDims++;
  if (e1 == null || (kind != 'D' && e2 == null)) { R.AppendLine("  FAIL " + label + ": edge not found (" + (e1 == null ? "first" : "second") + ")"); fails++; return; }
  d.ClearSelection2(true);
  bool s1 = v.SelectEntity(e1.E, false), s2 = kind == 'D' || v.SelectEntity(e2.E, true);
  object o = kind == 'H' ? d.AddHorizontalDimension2(tx, ty, 0) : kind == 'V' ? d.AddVerticalDimension2(tx, ty, 0) : kind == 'D' ? d.AddDiameterDimension2(tx, ty, 0) : d.AddDimension2(tx, ty, 0);
  d.ClearSelection2(true);
  if (o == null) { R.AppendLine("  FAIL " + label + ": dimension not created (select " + s1 + "/" + s2 + ")"); fails++; return; }
  var dd1 = (IDisplayDimension)o; var dm = (IDimension)dd1.GetDimension2(0);
  if (arc1 > 0) dm.SetArcEndCondition(1, arc1);
  if (arc2 > 0) dm.SetArcEndCondition(2, arc2);
  if (prefix != null) dd1.SetText((int)swDimensionTextParts_e.swDimensionTextPrefix, prefix);
  if (arc1 > 0 || arc2 > 0) d.ForceRebuild3(false);
  double val = dm.SystemValue / MM; bool ok = Math.Abs(val - exp) < 1e-6;
  if (!ok) fails++;
  R.AppendLine("  " + (ok ? "ok  " : "FAIL") + " " + label + ": SolidWorks " + val.ToString("0.######") + " mm, expected " + exp.ToString("0.######"));
 }

 // ---------- sheet, views, title block, saving ----------
 static void NewSheet(string tpl, double s1, double s2) {
  d = (IModelDoc2)sw.NewDocument(Tpl + tpl, 0, 0, 0); if (d == null) throw new Exception("drawing template failed " + tpl);
  dd = (IDrawingDoc)d; var sh = (ISheet)dd.GetCurrentSheet(); var p = (double[])sh.GetProperties2();
  sh.SetProperties2((int)p[0], (int)p[1], s1, s2, p[4] != 0, p[5], p[6], true);
  p = (double[])sh.GetProperties2(); if (p[2] != s1 || p[3] != s2) throw new Exception("sheet scale not applied");
  R.AppendLine("  sheet " + tpl + " " + (p[5] / MM) + "x" + (p[6] / MM) + " mm, scale " + p[2] + ":" + p[3] + ", first angle " + (p[4] != 0));
  if (p[4] == 0) throw new Exception("template is not first-angle projection");
 }
 static IView View(string model, string name, double x, double y, int mode, double scale = 0) {
  var v = (IView)dd.CreateDrawViewFromModelView3(model, name, x * MM, y * MM, 0);
  if (v == null) throw new Exception("view " + name + " of " + Path.GetFileName(model) + " failed");
  v.SetDisplayMode4(false, mode, false, true, false); v.SetDisplayTangentEdges2((int)swDisplayTangentEdges_e.swTangentEdgesHidden);
  if (scale > 0) { v.UseSheetScale = 0; v.ScaleDecimal = scale; }
  return v;
 }
 static void SheetScale(double s1, double s2, params IView[] views) {
  var sh = (ISheet)dd.GetCurrentSheet(); var p = (double[])sh.GetProperties2();
  sh.SetProperties2((int)p[0], (int)p[1], s1, s2, p[4] != 0, p[5], p[6], true);
  foreach (var v in views) v.UseSheetScale = 1;
  d.ForceRebuild3(false); p = (double[])sh.GetProperties2();
  if (p[2] != s1 || p[3] != s2) throw new Exception("sheet scale " + p[2] + ":" + p[3]);
  foreach (var v in views) { var r = (double[])v.ScaleRatio; if (Math.Abs(r[0] / r[1] - s1 / s2) > 1e-12) throw new Exception("view " + v.Name + " scale " + r[0] + ":" + r[1]); }
 }
 static IView Unfold(IView parent, double x, double y) {
  d.ClearSelection2(true);
  if (!d.Extension.SelectByID2(parent.Name, "DRAWINGVIEW", 0, 0, 0, false, 0, null, 0)) throw new Exception("select view " + parent.Name);
  var v = (IView)dd.CreateUnfoldedViewAt3(x * MM, y * MM, 0, false); d.ClearSelection2(true);
  if (v == null) throw new Exception("projected view failed at " + x + "," + y);
  v.SetDisplayTangentEdges2((int)swDisplayTangentEdges_e.swTangentEdgesHidden);
  return v;
 }
 static string Desc(string tag, IView v) {
  var o = Out(v); var t = (double[])v.ModelToViewTransform.ArrayData;
  // sheet direction of the model axes: rows of the rotation part (row-major, p' = p*R)
  Func<int, string> ax = i => "(" + t[3 * i].ToString("0.##") + "," + t[3 * i + 1].ToString("0.##") + ")";
  var sr = (double[])v.ScaleRatio;
  return "  view " + tag + " (" + v.Name + "), scale " + sr[0] + ":" + sr[1] + (v.UseSheetScale != 0 ? " (sheet)" : " (own)") + ": outline " + (o[0] / MM).ToString("0") + ".." + (o[2] / MM).ToString("0") + " x " + (o[1] / MM).ToString("0") + ".." + (o[3] / MM).ToString("0") +
         " mm; sheet direction of model X " + ax(0) + " Y " + ax(1) + " Z " + ax(2);
 }
 // the GB format links its title block to model properties ($PRPSHEET); the drawing gets literal texts instead, models stay untouched
 static void TitleBlock(Dictionary<string, string> vals) {
  dd.EditTemplate(); int n = 0;
  foreach (object o in (object[])((IView)dd.GetFirstView()).GetNotes()) {
   var note = (INote)o; string t = note.PropertyLinkedText ?? "";
   foreach (var kv in vals) if (t == "$PRPSHEET:\"" + kv.Key + "\"") { note.SetText(kv.Value); n++; }
  }
  dd.EditSheet(); d.ForceRebuild3(false);
  R.AppendLine("  title block fields set: " + n + " (" + string.Join(", ", vals.Select(kv => kv.Key + "=" + kv.Value)) + ")");
 }
 static void Note(string text, double x, double y) {
  var n = dd.CreateText2(text, x * MM, y * MM, 0, 3.5 * MM, 0);
  if (n == null) throw new Exception("note failed");
 }
 static void Save(string outDir, string name) {
  string p = Path.Combine(outDir, name + ".SLDDRW"), pdf = Path.ChangeExtension(p, ".pdf");
  foreach (string f in new[] { p, pdf }) if (File.Exists(f)) {   // keep the previous run
    string prev = Path.Combine(outDir, "prev"); Directory.CreateDirectory(prev);
    File.Copy(f, Path.Combine(prev, Path.GetFileNameWithoutExtension(f) + "_" + File.GetLastWriteTime(f).ToString("yyyyMMdd_HHmmss") + Path.GetExtension(f)), true);
   }
  var old = (IModelDoc2)sw.GetOpenDocumentByName(p);
  if (old != null) { if (old.GetSaveFlag()) throw new Exception(name + " open with unsaved changes"); sw.CloseDoc(p); }
  int e = 0, w = 0;
  if (!d.Extension.SaveAs3(p, 0, 1, null, null, ref e, ref w) || e != 0) throw new Exception("save " + name + " failed e=" + e);
  if (!d.Extension.SaveAs3(pdf, 0, 1, null, null, ref e, ref w) || e != 0) throw new Exception("pdf " + name + " failed e=" + e);
  R.AppendLine("  saved " + Path.GetFileName(p) + " (" + new FileInfo(p).Length + " B) and " + Path.GetFileName(pdf) + " (" + new FileInfo(pdf).Length + " B)");
  sw.CloseDoc(p);
 }
 static double Mass(IModelDoc2 m) { var mp = (IMassProperty)m.Extension.CreateMassProperty(); mp.UseSystemUnits = true; return mp.Mass; }

 // ---------- entry ----------
 public static string Run(string dir, string only) {
  try { sw = (ISldWorks)Marshal.GetActiveObject("SldWorks.Application"); }
  catch { sw = (ISldWorks)Activator.CreateInstance(Type.GetTypeFromProgID("SldWorks.Application")); }
  sw.Visible = true; mu = (IMathUtility)sw.GetMathUtility(); R = new StringBuilder(); fails = 0; nDims = 0;
  string outDir = Path.Combine(dir, "drawings"); Directory.CreateDirectory(outDir);
  string asmPath = Path.Combine(dir, "robot6.SLDASM");
  var am = (IModelDoc2)sw.GetOpenDocumentByName(asmPath);
  if (am == null) { int e = 0, w = 0; am = (IModelDoc2)sw.OpenDoc6(asmPath, (int)swDocumentTypes_e.swDocASSEMBLY, 1, "", ref e, ref w); if (am == null) throw new Exception("open asm failed " + e); R.AppendLine("opened robot6.SLDASM e=" + e + " w=" + w); }
  double dev = Asm6.ZeroPoseDeviation((IAssemblyDoc)am);
  AsmComps.Clear(); foreach (object o in (object[])((IAssemblyDoc)am).GetComponents(true)) { var c = (IComponent2)o; AsmComps[c.Name2] = c; }
  R.AppendLine("3f drawings " + DateTime.Now.ToString("yyyy-MM-dd HH:mm") + " (" + (only == "" ? "all" : only) + ")");
  R.AppendLine("robot6.SLDASM in memory: unsaved changes " + am.GetSaveFlag() + ", deviation from the SPEC zero pose " + dev.ToString("e3") + " m");
  if (dev > 1e-9) throw new Exception("robot6.SLDASM is not at the zero pose in memory (" + dev + " m); no drawings made");
  var sheetsAll = new[] { "ga", "upper_arm", "forearm", "flange" };
  for (int i = 0; i < sheetsAll.Length; i++) {
   string k = sheetsAll[i]; if (only != "" && !only.Split(',').Contains(k)) continue;
   try { if (k == "ga") GA(dir, outDir, am); else Part(dir, outDir, k, i + 1); }
   catch (Exception ex) { R.AppendLine("ERROR in " + k + ": " + ex); File.WriteAllText(Path.Combine(outDir, "drawings_report.txt"), R.ToString(), new UTF8Encoding(true)); throw new Exception(ex.Message + System.Environment.NewLine + R, ex); }
  }
  R.AppendLine("dimensions " + nDims + ", failed checks " + fails);
  File.WriteAllText(Path.Combine(outDir, "drawings_report.txt"), R.ToString(), new UTF8Encoding(true));
  if (fails > 0) throw new Exception(fails + " drawing dimension checks failed:\r\n" + R);
  return R.ToString();
 }

 // ---------- general arrangement ----------
 static void GA(string dir, string outDir, IModelDoc2 am) {
  string asmPath = am.GetPathName();
  R.AppendLine("R6-00 robot6 general arrangement");
  NewSheet("gb_a2.drwdot", 1, 3);
  var front = View(asmPath, "*前视", 197, 300, (int)swDisplayMode_e.swHIDDEN);
  var left = Unfold(front, 405, 300);
  var top = Unfold(front, 197, 170);
  var iso = View(asmPath, "*等轴测", 527, 318, (int)swDisplayMode_e.swSHADED_EDGES, 1.0 / 8);
  SheetScale(1, 3, front, left, top);
  foreach (var t in new[] { Tuple.Create("front", front), Tuple.Create("projected right", left), Tuple.Create("projected below", top), Tuple.Create("iso", iso) }) R.AppendLine(Desc(t.Item1, t.Item2));

  // zero pose (Asm6.Frames): J2 (60, 200), J3 (310, 200), J5 = wrist centre W (530, 240), J6 along X through W, flange face at W + d6
  var L = Edges(front, true); R.AppendLine("  front view: " + L.Count + " visible edges");
  Ed j2 = Circ(L, null, Z, 60, 200, double.NaN, 0), j3 = Circ(L, null, Z, 310, 200, double.NaN, 0), j5 = Circ(L, null, Z, 530, 240, double.NaN, 0);
  Ed face = Circ(L, "flange", X, 600, 240, 0, 0);
  Ed foot = L.Where(e => e.Comp == "base" && (e.Circle ? Math.Abs(e.Ax[Y]) > 0.9999 && Nr(e.C[Y], 0) : Math.Abs(e.Dir[X]) > 0.9999 && Nr(e.P0[Y], 0) && Nr(e.P1[Y], 0))).FirstOrDefault();
  foreach (var t in new[] { Tuple.Create("J2", j2), Tuple.Create("J3", j3), Tuple.Create("J5", j5), Tuple.Create("flange face", face), Tuple.Create("base foot", foot) })
   R.AppendLine("  edge " + t.Item1 + ": " + (t.Item2 == null ? "not found" : t.Item2.Comp + (t.Item2.Circle ? " circle r" + t.Item2.R.ToString("0.##") + " at (" + string.Join(", ", t.Item2.C.Select(c => c.ToString("0.##"))) + ")" : " line y " + t.Item2.P0[Y].ToString("0.##") + " (" + t.Item2.P0[X].ToString("0.#") + ".." + t.Item2.P1[X].ToString("0.#") + ")")));
  var o = Out(front); double top1 = o[3] + 10 * MM, top2 = o[3] + 20 * MM;
  Func<Ed, Ed, double> mx = (a, b) => (S(front, Pt(a))[0] + S(front, Pt(b))[0]) / 2;
  Func<Ed, Ed, double> my = (a, b) => (S(front, Pt(a))[1] + S(front, Pt(b))[1]) / 2;
  if (j2 != null && j3 != null) Dim(front, "a2 (J2-J3)", 'H', 250, j2, j3, mx(j2, j3), top1); else Dim(front, "a2 (J2-J3)", 'H', 250, j2, j3, 0, 0);
  if (j3 != null && j5 != null) Dim(front, "d4 (J3-J5 horizontal)", 'H', 220, j3, j5, mx(j3, j5), top1); else Dim(front, "d4", 'H', 220, j3, j5, 0, 0);
  if (j5 != null && face != null) Dim(front, "d6 (J5-flange face)", 'H', 70, j5, face, mx(j5, face), top2); else Dim(front, "d6", 'H', 70, j5, face, 0, 0);
  if (j3 != null && j5 != null) Dim(front, "a3 (J3-J5 vertical)", 'V', 40, j3, j5, o[2] + 10 * MM, my(j3, j5)); else Dim(front, "a3", 'V', 40, j3, j5, 0, 0);
  if (foot != null && j2 != null) Dim(front, "d1 (J2 above the table plane y = 0)", 'V', 200, foot, j2, o[0] - 10 * MM, my(foot, j2)); else Dim(front, "J2 height", 'V', 0, foot, j2, 0, 0);

  // envelope from the exact extreme points of the solid bodies
  var ext = Envelope((IAssemblyDoc)am); double mass = Mass(am);
  R.AppendLine("  envelope at zero pose (mm): X " + ext[0].ToString("0.0") + ".." + ext[3].ToString("0.0") + ", Y " + ext[1].ToString("0.0") + ".." + ext[4].ToString("0.0") + ", Z " + ext[2].ToString("0.0") + ".." + ext[5].ToString("0.0") + "; mass " + mass.ToString("0.000") + " kg");

  // bill of materials and balloons
  var bom = iso.InsertBomTable4(true, 0, 0, (int)swBOMConfigurationAnchorType_e.swBOMConfigurationAnchor_BottomRight, (int)swBomType_e.swBomType_TopLevelOnly, iso.ReferencedConfiguration, BomTpl, false, (int)swNumberingType_e.swNumberingType_Detailed, false);
  if (bom == null) bom = iso.InsertBomTable4(false, 584 * MM, 66 * MM, (int)swBOMConfigurationAnchorType_e.swBOMConfigurationAnchor_BottomRight, (int)swBomType_e.swBomType_TopLevelOnly, iso.ReferencedConfiguration, BomTpl, false, (int)swNumberingType_e.swNumberingType_Detailed, false);
  if (bom == null) throw new Exception("BOM insertion failed");
  var tb = (ITableAnnotation)bom; int rows = tb.RowCount, cols = tb.ColumnCount, named = 0, nameCol = -1, codeCol = -1;
  for (int r = 0; r < rows; r++) for (int c = 0; c < cols; c++) {
    string h = (tb.DisplayedText[r, c] ?? "").Replace(" ", ""); if (h == "名称") nameCol = c; if (h == "代号") codeCol = c;
   }
  if (nameCol < 0 || codeCol < 0) throw new Exception("BOM template columns 代号/名称 not found");
  for (int r = 0; r < rows; r++) {   // the GB properties are not set in the parts; fill code and name from each row's component
   object[] rc = (object[])bom.GetComponents2(r, iso.ReferencedConfiguration); if (rc == null || rc.Length == 0) continue;
   string n = ((IComponent2)rc[0]).Name2; n = n.Substring(n.LastIndexOf('/') + 1); n = n.Substring(0, n.LastIndexOf('-'));
   if (!Names.ContainsKey(n)) throw new Exception("BOM row component " + n + " unknown");
   tb.Text[r, codeCol] = Code(n); tb.Text[r, nameCol] = Names[n]; named++;
  }
  R.AppendLine("  BOM " + rows + " x " + cols + ", names filled " + named + ":");
  for (int r = 0; r < rows; r++) R.AppendLine("   | " + string.Join(" | ", Enumerable.Range(0, cols).Select(c => (tb.DisplayedText[r, c] ?? "").Replace("\r\n", " "))));
  d.ClearSelection2(true); d.Extension.SelectByID2(iso.Name, "DRAWINGVIEW", 0, 0, 0, false, 0, null, 0);
  var ab = (IAutoBalloonOptions)dd.CreateAutoBalloonOptions();
  ab.Layout = (int)swBalloonLayoutType_e.swDetailingBalloonLayout_Top; ab.Style = (int)swBalloonStyle_e.swBS_Circular;
  ab.UpperTextContent = (int)swBalloonTextContent_e.swBalloonTextItemNumber;
  object[] balloons = (object[])dd.AutoBalloon5((AutoBalloonOptions)ab); d.ClearSelection2(true);
  R.AppendLine("  balloons " + (balloons == null ? 0 : balloons.Length));

  Note("技术要求\r\n" +
       "1. 图示为零位（q1…q6 = 0）。运动参数（SPEC_3a v3.0，mm）：a1 = 60，d1 = 200，a2 = 250，a3 = 40，d4 = 220，d6 = 70，工具 100。\r\n" +
       "2. 六个关节均为同轴直驱：J2、J3、J5 为一体化关节模组，J1、J4、J6 电机与关节同轴内置。\r\n" +
       "3. 零位外形 " + (ext[3] - ext[0]).ToString("0") + " × " + (ext[5] - ext[2]).ToString("0") + " × " + (ext[4] - ext[1]).ToString("0") + "（长 × 宽 × 高，SolidWorks 实体极值点）；总质量 " + mass.ToString("0.00") + " kg（电机按实心钢计）。\r\n" +
       "4. 软限位：腕心与 TCP 距桌面不低于 80 mm；腕部限位 S3 见 SPEC_3a 第 5b 节。\r\n" +
       "5. 尺寸均由 SolidWorks 在模型边线上标注，与 SPEC 的核对见 drawings_report.txt。\r\n" +
       "6. J1、J6 电机装在转台与腕部壳体内，等轴测图中不可见，未引序号，见明细栏。", 30, 118);
  TitleBlock(new Dictionary<string, string> { { "名称", "六轴桌面机械臂 总装图" }, { "代号", "R6-00" }, { "材料", "见明细栏" }, { "质量", mass.ToString("0.00") },
   { "共X张", Sheets.ToString() }, { "第X张", "1" }, { "版本", "v3.0" }, { "设计日期", DateTime.Now.ToString("yyyy-MM-dd") } });
  Save(outDir, "R6-00_robot6_GA");
 }
 // tight axis-aligned envelope (mm) of all solid bodies in assembly coordinates: [xmin ymin zmin xmax ymax zmax]
 static double[] Envelope(IAssemblyDoc asm) {
  var u = new[] { 1e9, 1e9, 1e9, -1e9, -1e9, -1e9 };
  foreach (object co in (object[])asm.GetComponents(true)) {
   var c = (IComponent2)co; double[] t = (double[])c.Transform2.ArrayData;
   foreach (object bo in (object[])((IPartDoc)c.GetModelDoc2()).GetBodies2((int)swBodyType_e.swSolidBody, true))
    for (int k = 0; k < 6; k++) {
     double[] w = new double[3]; w[k % 3] = k < 3 ? -1 : 1;
     double dx = t[0] * w[0] + t[1] * w[1] + t[2] * w[2], dy = t[3] * w[0] + t[4] * w[1] + t[5] * w[2], dz = t[6] * w[0] + t[7] * w[1] + t[8] * w[2];
     double ex, ey, ez; if (!((IBody2)bo).GetExtremePoint(dx, dy, dz, out ex, out ey, out ez)) throw new Exception("GetExtremePoint failed " + c.Name2);
     double[] p = Xf(t, new[] { ex, ey, ez }, false);
     u[k] = k < 3 ? Math.Min(u[k], p[k % 3]) : Math.Max(u[k], p[k % 3]);
    }
  }
  return u;
 }

 // ---------- part drawings ----------
 static void Part(string dir, string outDir, string key, int sheetNo) {
  string path = Path.Combine(dir, key + ".SLDPRT"), code = Code(key);
  R.AppendLine(code + " " + key);
  var pm = (IModelDoc2)sw.GetOpenDocumentByName(path);
  if (pm == null) { int e = 0, w = 0; pm = (IModelDoc2)sw.OpenDoc6(path, (int)swDocumentTypes_e.swDocPART, 1, "", ref e, ref w); if (pm == null) throw new Exception("open failed " + key); }
  string db; string mat = ((IPartDoc)pm).GetMaterialPropertyName2("", out db); double mass = Mass(pm);
  bool small = key == "flange";
  NewSheet("gb_a3.drwdot", small ? 2 : 1, small ? 1 : 2);
  var main = View(path, small ? "*右视" : "*前视", 140, 200, (int)swDisplayMode_e.swHIDDEN);
  var side = Unfold(main, small ? 280 : 318, 200);
  var below = Unfold(main, 140, small ? 100 : 128);
  var iso = View(path, "*等轴测", 335, small ? 150 : 125, (int)swDisplayMode_e.swSHADED_EDGES);
  SheetScale(small ? 2 : 1, small ? 1 : 2, main, side, below, iso);  if (small) { iso.UseSheetScale = 0; iso.ScaleDecimal = 1; d.ForceRebuild3(false); }   // a 2:1 iso would reach the title block
  foreach (var t in new[] { Tuple.Create("main", main), Tuple.Create("projected right", side), Tuple.Create("projected below", below), Tuple.Create("iso", iso) }) R.AppendLine(Desc(t.Item1, t.Item2));
  R.AppendLine("  centre marks: " + main.AutoInsertCenterMarks2((int)swAutoInsertCenterMarkTypes_e.swAutoInsertCenterMarkType_Hole, 0, false, false, true, 0, 0, true, true, 0));
  var L = Edges(main, false); var B = Edges(below, false); var Sd = Edges(side, false);
  R.AppendLine("  visible edges: main " + L.Count + ", below " + B.Count + ", right " + Sd.Count);
  var o = Out(main); var ob = Out(below); var os = Out(side); string extra;
  Func<IView, Ed, Ed, double> mx = (v, a, b) => (S(v, Pt(a))[0] + S(v, Pt(b))[0]) / 2;
  Func<IView, Ed, Ed, double> my = (v, a, b) => (S(v, Pt(a))[1] + S(v, Pt(b))[1]) / 2;
  Func<IView, Ed, double, double[]> off = (v, a, k) => { var p = S(v, Pt(a)); return new[] { p[0] + k * MM, p[1] + k * MM }; };
  if (key == "upper_arm") {
   Ed h0 = Circ(L, null, Z, 0, 0, double.NaN, 25), h1 = Circ(L, null, Z, 250, 0, double.NaN, 25), s2 = Circ(L, null, Z, 0, 0, double.NaN, 10), s3 = Circ(L, null, Z, 250, 0, double.NaN, 10);
   Dim(main, "a2 hub spacing", 'H', 250, h0, h1, h0 == null || h1 == null ? 0 : mx(main, h0, h1), o[3] + 10 * MM);
   Dim(main, "overall length", 'H', 300, h0, h1, h0 == null || h1 == null ? 0 : mx(main, h0, h1), o[3] + 20 * MM, 3, 3);
   var p = h0 == null ? new double[2] : off(main, h0, -24); Dim(main, "hub diameter", 'D', 50, h0, null, p[0], p[1] - 0.012, 0, 0, "2×");
   p = s2 == null ? new double[2] : off(main, s2, 18); Dim(main, "J2 shaft diameter", 'D', 20, s2, null, p[0], o[1] - 8 * MM);
   p = s3 == null ? new double[2] : off(main, s3, 18); Dim(main, "J3 shaft diameter", 'D', 20, s3, null, p[0], o[1] - 8 * MM);
   // below: view from above (first angle), sheet vertical = model Z
   Ed zo = Line(B, null, X, e => Nr(e.P0[Z], 15) && Nr(e.P0[Y], 16)), zi = Line(B, null, X, e => Nr(e.P0[Z], 9) && Nr(e.P0[Y], 16)), zm = Line(B, null, X, e => Nr(e.P0[Z], -9) && Nr(e.P0[Y], 16));
   Dim(below, "side plate thickness", 'V', 6, zo, zi, ob[2] + 8 * MM, zo == null || zi == null ? 0 : my(below, zo, zi));
   Dim(below, "gap between the plates", 'V', 18, zi, zm, ob[2] + 16 * MM, zi == null || zm == null ? 0 : my(below, zi, zm));
   Ed a = Circ(B, null, Z, 250, 0, 29, 10), b = Circ(B, null, Z, 250, 0, -37, 10);
   Dim(below, "J3 shaft length", 'V', 66, a, b, ob[2] + 24 * MM, a == null || b == null ? 0 : my(below, a, b));
   extra = "3. 关节孔距 a2 = 250 mm（SPEC_3a v3.0）；J2、J3 轴 <MOD-DIAM>20 与关节模组轴承配合。";
  } else if (key == "forearm") {
   Ed bore = Circ(L, null, Z, 220, 0, double.NaN, 8), ring = Circ(L, null, Z, 220, 0, double.NaN, 26.5), face = Circ(L, null, X, 30, 0, 0, 26), end = Circ(L, null, X, -28, 0, 0, 10);
   Dim(main, "J4 flange face to J5", 'H', 190, face, bore, face == null || bore == null ? 0 : mx(main, face, bore), o[3] + 10 * MM);
   Dim(main, "overall length (J4 shaft end to the J5 bearing ring r26.5; the r25 fork arc lies behind it)", 'H', 274.5, end, ring, end == null || ring == null ? 0 : mx(main, end, ring), o[3] + 20 * MM, 0, 3);
   var p = bore == null ? new double[2] : off(main, bore, 20); Dim(main, "J5 bore diameter", 'D', 16, bore, null, p[0], o[1] - 8 * MM);
   Ed sh = Circ(Sd, null, X, double.NaN, 0, 0, 10), fl = Circ(Sd, null, X, double.NaN, 0, 0, 26);
   p = sh == null ? new double[2] : off(side, sh, 14); Dim(side, "J4 shaft diameter", 'D', 20, sh, null, p[0], os[3] + 6 * MM);
   p = fl == null ? new double[2] : off(side, fl, 22); Dim(side, "J4 flange diameter", 'D', 52, fl, null, p[0], os[1] - 6 * MM);
   Ed po = Line(B, null, X, e => Nr(e.P0[Z], 14) && Nr(e.P0[Y], 20)), pi = Line(B, null, X, e => Nr(e.P0[Z], 9) && Nr(e.P0[Y], 20));
   Ed fo = Line(B, null, X, e => Nr(e.P0[Z], 30) && Nr(e.P0[Y], 25)), fi = Line(B, null, X, e => Nr(e.P0[Z], 22) && Nr(e.P0[Y], 25)), fm = Line(B, null, X, e => Nr(e.P0[Z], -22) && Nr(e.P0[Y], 25));
   Dim(below, "side plate thickness", 'V', 5, po, pi, ob[0] - 8 * MM, po == null || pi == null ? 0 : my(below, po, pi));
   Dim(below, "fork cheek thickness", 'V', 8, fo, fi, ob[2] + 8 * MM, fo == null || fi == null ? 0 : my(below, fo, fi));
   Dim(below, "fork opening", 'V', 44, fi, fm, ob[2] + 16 * MM, fi == null || fm == null ? 0 : my(below, fi, fm));
   extra = "3. J4 安装端面至 J5 轴线 190 mm，对应 SPEC_3a v3.0 的 d4 = 220 mm（J4 原点在端面内侧 30 mm）。";
  } else {
   var holes = L.Where(e => e.Circle && Math.Abs(e.Ax[X]) > 0.9999 && Nr(e.R, 2.5) && Nr(Math.Sqrt(e.C[Y] * e.C[Y] + e.C[Z] * e.C[Z]), 18)).ToList();
   Ed h0 = holes.FirstOrDefault(), h3 = h0 == null ? null : holes.FirstOrDefault(e => Nr(e.C[Y], -h0.C[Y]) && Nr(e.C[Z], -h0.C[Z]));
   Ed rim = Circ(L, null, X, double.NaN, 0, 0, 25);
   R.AppendLine("  hole circles found: " + holes.Count);
   Dim(main, "bolt circle (opposite hole centres)", 'A', 36, h0, h3, h0 == null ? 0 : off(main, h0, 0)[0], o[3] + 8 * MM, 0, 0, "PCD ");
   var p = h0 == null ? new double[2] : off(main, h0, 10); Dim(main, "hole diameter", 'D', 5, h0, null, p[0] + 0.02, p[1] + 0.01, 0, 0, "6×");
   p = rim == null ? new double[2] : off(main, rim, -40); Dim(main, "outside diameter", 'D', 50, rim, null, p[0], o[1] - 8 * MM);
   Ed f0 = Circ(Sd, null, X, 62, 0, 0, 0), f1 = Circ(Sd, null, X, 70, 0, 0, 0);
   Dim(side, "thickness", 'H', 8, f0, f1, f0 == null || f1 == null ? 0 : mx(side, f0, f1), os[3] + 8 * MM);
   extra = "3. 6×<MOD-DIAM>5 通孔均布于 <MOD-DIAM>36 分布圆，与 J6 输出端 <MOD-DIAM>50 配合；外缘倒圆 R1.5。";
  }
  Note("技术要求\r\n1. 材料 " + mat + "，质量 " + mass.ToString("0.000") + " kg（SolidWorks 计算）。\r\n2. 未注尺寸以三维模型 " + key + ".SLDPRT 为准。\r\n" + extra, 30, small ? 62 : 80);
  TitleBlock(new Dictionary<string, string> { { "名称", Names[key] }, { "代号", code }, { "材料", mat }, { "质量", mass.ToString("0.000") },
   { "共X张", Sheets.ToString() }, { "第X张", sheetNo.ToString() }, { "版本", "v3.0" }, { "设计日期", DateTime.Now.ToString("yyyy-MM-dd") } });
  Save(outDir, code + "_" + key);
 }
}
