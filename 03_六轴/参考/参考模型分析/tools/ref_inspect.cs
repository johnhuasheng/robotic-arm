using System;
using System.IO;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using SolidWorks.Interop.sldworks;
using SolidWorks.Interop.swconst;
// Read-only inspection of reference assemblies. Never saves the reference documents:
// only PNG export (SaveAs3 with Copy) and in-memory display changes; Close discards them.
public static class RefInspect {
 static ISldWorks sw;
 static StreamWriter W(string p){ return new StreamWriter(p,false,new UTF8Encoding(true)); }
 static string F(double v){ return (v*1000).ToString("0.###"); } // m -> mm
 static void Connect(){
  try { sw=(ISldWorks)Marshal.GetActiveObject("SldWorks.Application"); }
  catch { sw=(ISldWorks)Activator.CreateInstance(Type.GetTypeFromProgID("SldWorks.Application")); }
  sw.Visible=true; sw.UserControl=true; // keep SW alive when the last document closes
 }
 static IModelDoc2 GetOpen(string file){
  IModelDoc2 m=(IModelDoc2)sw.GetOpenDocumentByName(file);
  if(m==null) throw new Exception("Document not open: "+file);
  int e=0; sw.ActivateDoc3(m.GetTitle(),false,0,ref e);
  return m;
 }
 public static void Deps(string file,string outTxt){
  Connect();
  using(StreamWriter o=W(outTxt)){
   o.WriteLine("SW revision="+sw.RevisionNumber());
   string[] d=(string[])sw.GetDocumentDependencies2(file,true,true,false);
   int miss=0;
   if(d!=null) for(int i=0;i+1<d.Length;i+=2){ bool ex=File.Exists(d[i+1]); if(!ex)miss++; o.WriteLine((ex?"OK  ":"MISSING  ")+d[i]+" | "+d[i+1]); }
   o.WriteLine("dependencies="+(d==null?0:d.Length/2)+" missing="+miss);
  }
 }
 public static void OpenInspect(string file,string outDir,string prefix){
  Connect();
  int e=0,w=0;
  DateTime t0=DateTime.Now;
  IModelDoc2 m=(IModelDoc2)sw.GetOpenDocumentByName(file);
  if(m!=null){ if(!m.IsOpenedReadOnly()) throw new Exception("Already open but not read-only: "+file); e=-1; } // reuse our earlier read-only open
  else m=(IModelDoc2)sw.OpenDoc6(file,(int)swDocumentTypes_e.swDocASSEMBLY,
   (int)(swOpenDocOptions_e.swOpenDocOptions_Silent|swOpenDocOptions_e.swOpenDocOptions_ReadOnly),"",ref e,ref w);
  using(StreamWriter o=W(Path.Combine(outDir,prefix+"_open_report.txt"))){
   o.WriteLine("file="+file);
   o.WriteLine("OpenDoc6 errors="+e+" warnings="+w+" seconds="+(DateTime.Now-t0).TotalSeconds.ToString("0.0"));
   if(m==null){ o.WriteLine("OPEN FAILED"); throw new Exception("OpenDoc6 failed err="+e+" warn="+w); }
   o.WriteLine("title="+m.GetTitle()+" readOnly="+m.IsOpenedReadOnly()+" saveFlag="+m.GetSaveFlag());
   int nww=m.Extension.GetWhatsWrongCount(); o.WriteLine("WhatsWrongCount="+nww);
   if(nww>0){
    object fo,co,wo; m.Extension.GetWhatsWrong(out fo,out co,out wo);
    object[] fs=(object[])fo; int[] cs=(int[])co; bool[] ws=(bool[])wo;
    for(int i=0;fs!=null&&i<fs.Length;i++) o.WriteLine("  WW "+((IFeature)fs[i]).Name+" code="+cs[i]+" warningOnly="+ws[i]);
   }
   IAssemblyDoc a=(IAssemblyDoc)m;
   double[] bb=(double[])a.GetBox(0);
   o.WriteLine("assemblyBox_mm min=("+F(bb[0])+","+F(bb[1])+","+F(bb[2])+") max=("+F(bb[3])+","+F(bb[4])+","+F(bb[5])+")");
   object[] comps=(object[])a.GetComponents(false);
   o.WriteLine("components(all levels)="+comps.Length+" topLevel="+((object[])a.GetComponents(true)).Length);
  }
  IAssemblyDoc asm=(IAssemblyDoc)m;
  using(StreamWriter c=W(Path.Combine(outDir,prefix+"_components.csv"))){
   c.WriteLine("depth,name,file,suppression,visible,ox_mm,oy_mm,oz_mm,R11,R12,R13,R21,R22,R23,R31,R32,R33,xmin,ymin,zmin,xmax,ymax,zmax");
   foreach(object co in (object[])asm.GetComponents(false)){
    IComponent2 k=(IComponent2)co;
    string n=k.Name2; int depth=n.Split('/').Length-1;
    string row=depth+",\""+n+"\",\""+Path.GetFileName(k.GetPathName())+"\","+k.GetSuppression2()+","+k.Visible;
    MathTransform t=k.Transform2;
    if(t!=null){ double[] d=(double[])t.ArrayData; row+=","+F(d[9])+","+F(d[10])+","+F(d[11]); for(int i=0;i<9;i++) row+=","+d[i].ToString("0.####"); }
    else row+=",,,,,,,,,,,,";
    object bo=null; try{ bo=k.GetBox(false,false);}catch{}
    double[] b=bo as double[];
    if(b!=null){ for(int i=0;i<6;i++) row+=","+F(b[i]); } else row+=",,,,,,";
    c.WriteLine(row);
   }
  }
  using(StreamWriter o=W(Path.Combine(outDir,prefix+"_mates.txt"))){
   o.WriteLine("Top-level mates. EntityParams in assembly space; lengths in mm. Cylinder/axis: point(xyz) dir(xyz) radius.");
   IFeature f=(IFeature)m.FirstFeature();
   while(f!=null){
    if(f.GetTypeName2()=="MateGroup") DumpMates(o,(IFeature)f.GetFirstSubFeature(),"");
    f=(IFeature)f.GetNextFeature();
   }
  }
 }
 static void DumpMates(StreamWriter o,IFeature s,string ind){
  while(s!=null){
   string tn=s.GetTypeName2();
   IMate2 mt=s.GetSpecificFeature2() as IMate2;
   string line=ind+s.Name+" ["+tn+"] supp="+s.IsSuppressed();
   if(mt!=null){
    line+=" type="+mt.Type+" align="+mt.Alignment;
    for(int i=0;i<mt.GetMateEntityCount();i++){
     IMateEntity2 me=mt.MateEntity(i);
     IComponent2 rc=me.ReferenceComponent;
     line+="\n"+ind+"   E"+i+" comp="+(rc==null?"(none)":rc.Name2)+" refType="+me.ReferenceType2;
     double[] p=null; try{p=(double[])me.EntityParams;}catch{}
     if(p!=null){ line+=" p=("; for(int j=0;j<p.Length;j++) line+=(j>0?",":"")+(j<3||j==6?F(p[j]):p[j].ToString("0.####")); line+=")"; }
    }
   } else if(tn=="FtrFolder"||tn=="MateGroup"){
    o.WriteLine(line); DumpMates(o,(IFeature)s.GetFirstSubFeature(),ind+"  "); s=(IFeature)s.GetNextSubFeature(); continue;
   }
   o.WriteLine(line);
   s=(IFeature)s.GetNextSubFeature();
  }
 }
 // Hide components whose top name (before '-<n>') matches one of the given stems; display only, never saved.
 public static string Hide(string file,string stems){ return SetVis(file,stems,(int)swComponentVisibilityState_e.swComponentHidden); }
 public static string Show(string file,string stems){ return SetVis(file,stems,(int)swComponentVisibilityState_e.swComponentVisible); }
 static string SetVis(string file,string stems,int vis){
  Connect(); IModelDoc2 m=GetOpen(file); StringBuilder r=new StringBuilder();
  if(string.IsNullOrEmpty(stems)) return "";
  string[] ss=stems.Split(';');
  foreach(object co in (object[])((IAssemblyDoc)m).GetComponents(false)){
   IComponent2 k=(IComponent2)co; string leaf=k.Name2.Substring(k.Name2.LastIndexOf('/')+1);
   int dash=leaf.LastIndexOf('-'); string stem=dash>0?leaf.Substring(0,dash):leaf;
   foreach(string s in ss) if(s.Length>0&&string.Equals(stem,s,StringComparison.OrdinalIgnoreCase)){ k.Visible=vis; r.AppendLine((vis==0?"hidden ":"shown ")+k.Name2); break; }
  }
  m.GraphicsRedraw2(); return r.ToString();
 }
 public static string Views(string file,string outDir,string prefix,string viewSpec){
  Connect(); IModelDoc2 m=GetOpen(file); StringBuilder r=new StringBuilder();
  m.ClearSelection2(true);
  m.Extension.SetUserPreferenceToggle((int)swUserPreferenceToggle_e.swViewDisplayHideAllTypes,0,true);
  IModelView v=(IModelView)m.ActiveView;
  v.DisplayMode=(int)swViewDisplayMode_e.swViewDisplayMode_ShadedWithEdges;
  // viewSpec: name=viewId[:rotX:rotY] entries separated by ';' (rotations in degrees about screen axes)
  foreach(string item in viewSpec.Split(';')){
   if(item.Length==0)continue;
   string[] kv=item.Split('='); string[] parts=kv[1].Split(':');
   m.ShowNamedView2("",int.Parse(parts[0]));
   if(parts.Length==3) v.RotateAboutCenter(double.Parse(parts[1])*Math.PI/180,double.Parse(parts[2])*Math.PI/180);
   m.ViewZoomtofit2(); m.GraphicsRedraw2();
   string p=Path.Combine(outDir,prefix+"_"+kv[0]+".png");
   if(File.Exists(p)) File.Delete(p);
   int e=0,w=0;
   bool ok=m.Extension.SaveAs3(p,0,(int)(swSaveAsOptions_e.swSaveAsOptions_Silent|swSaveAsOptions_e.swSaveAsOptions_Copy),null,null,ref e,ref w);
   r.AppendLine(kv[0]+" SaveAs3="+ok+" err="+e+" warn="+w+" exists="+File.Exists(p)+" bytes="+(File.Exists(p)?new FileInfo(p).Length:0));
  }
  return r.ToString();
 }
 // Section through an assembly reference plane chosen by its normal axis (0=X,1=Y,2=Z) and offset (m).
 public static string Section(string file,int axis,double offset,bool reverse){ return Section(file,axis,offset,reverse,0); }
 public static string Section(string file,int axis,double offset,bool reverse,double rotYdeg){
  Connect(); IModelDoc2 m=GetOpen(file);
  IFeature f=(IFeature)m.FirstFeature(); IRefPlane pl=null; string nm="";
  while(f!=null){
   if(f.GetTypeName2()=="RefPlane"){
    IRefPlane rp=(IRefPlane)f.GetSpecificFeature2(); double[] t=(double[])rp.Transform.ArrayData;
    // plane normal = local Z = third row of rotation
    double[] nz={t[6],t[7],t[8]};
    if(Math.Abs(Math.Abs(nz[axis])-1)<1e-9 && Math.Abs(t[9]*nz[0]+t[10]*nz[1]+t[11]*nz[2])<1e-9){ pl=rp; nm=f.Name; break; }
   }
   f=(IFeature)f.GetNextFeature();
  }
  if(pl==null) throw new Exception("No origin reference plane with normal axis "+axis);
  IModelViewManager mvm=m.ModelViewManager; SectionViewData d=mvm.CreateSectionViewData();
  d.FirstPlane=pl; d.FirstOffset=offset; d.FirstReverseDirection=reverse; d.ShowSectionCap=true; d.GraphicsOnlySection=true;
  d.FirstRotationY=rotYdeg*Math.PI/180;
  bool ok=mvm.CreateSectionView(d); m.GraphicsRedraw2();
  string n="?";
  try{ MathPoint pp; MathVector pv; d.GetFirstPlaneParameters(out pp,out pv); if(pv!=null) n=string.Join(",",Array.ConvertAll((double[])pv.ArrayData,x=>x.ToString("0.####"))); }
  catch(Exception ex){ n="GetFirstPlaneParameters failed: "+ex.Message; }
  return "plane="+nm+" axis="+axis+" offset="+offset+" reverse="+reverse+" rotY="+rotYdeg+" CreateSectionView="+ok+" normal=("+n+")";
 }
 // For components whose leaf name contains one of the patterns: largest cylindrical face axis, in assembly space (mm).
 public static void Axes(string file,string patterns,string outCsv){
  Connect(); IModelDoc2 m=GetOpen(file); IMathUtility mu=(IMathUtility)sw.GetMathUtility();
  string[] ps=patterns.Split(';');
  int rs=((IAssemblyDoc)m).ResolveAllLightWeightComponents(false); // in memory only; lightweight parts expose no B-rep
  using(StreamWriter o=W(outCsv)){
   File.WriteAllText(outCsv+".status.txt","ResolveAllLightWeightComponents="+rs+"\r\n");
   o.WriteLine("name,radius_mm,px,py,pz,dx,dy,dz,origin_x,origin_y,origin_z");
   foreach(object co in (object[])((IAssemblyDoc)m).GetComponents(false)){
    IComponent2 k=(IComponent2)co; string leaf=k.Name2.Substring(k.Name2.LastIndexOf('/')+1); bool hit=false;
    foreach(string p in ps) if(p.Length>0&&leaf.IndexOf(p,StringComparison.OrdinalIgnoreCase)>=0) hit=true;
    if(!hit||k.IsSuppressed()) continue;
    object info; object[] bodies=k.GetBodies3((int)swBodyType_e.swSolidBody,out info) as object[];
    if(bodies==null) continue;
    double best=-1; double[] cp=null;
    foreach(object bo in bodies) foreach(object fo in (object[])((IBody2)bo).GetFaces()){
     ISurface s=(ISurface)((IFace2)fo).GetSurface();
     if(s.IsCylinder()){ double[] c=(double[])s.CylinderParams; if(c[6]>best){best=c[6];cp=c;} }
    }
    if(cp==null) continue;
    MathTransform t=k.Transform2;
    MathPoint pt=(MathPoint)mu.CreatePoint(new double[]{cp[0],cp[1],cp[2]});
    MathVector dv=(MathVector)mu.CreateVector(new double[]{cp[3],cp[4],cp[5]});
    MathPoint org=(MathPoint)mu.CreatePoint(new double[]{0,0,0});
    if(t!=null){ pt=(MathPoint)pt.MultiplyTransform(t); dv=(MathVector)dv.MultiplyTransform(t); org=(MathPoint)org.MultiplyTransform(t); }
    double[] P=(double[])pt.ArrayData,D=(double[])dv.ArrayData,O=(double[])org.ArrayData;
    o.WriteLine("\""+k.Name2+"\","+F(best)+","+F(P[0])+","+F(P[1])+","+F(P[2])+","+D[0].ToString("0.####")+","+D[1].ToString("0.####")+","+D[2].ToString("0.####")+","+F(O[0])+","+F(O[1])+","+F(O[2]));
   }
  }
 }
 public static string RemoveSection(string file){ Connect(); IModelDoc2 m=GetOpen(file); return "RemoveSectionView="+m.ModelViewManager.RemoveSectionView(); }
 public static string Close(string file){
  Connect(); IModelDoc2 m=(IModelDoc2)sw.GetOpenDocumentByName(file);
  if(m==null) return "not open";
  bool ro=m.IsOpenedReadOnly(); bool dirty=m.GetSaveFlag();
  if(!ro) throw new Exception("Refusing: document not opened read-only, inspect manually");
  sw.CloseDoc(m.GetTitle());
  return "closed readOnly="+ro+" hadDisplayChanges="+dirty+" (discarded, not saved) stillOpen="+(sw.GetOpenDocumentByName(file)!=null);
 }
}
