using System;
using System.IO;
using System.Runtime.InteropServices;
using SolidWorks.Interop.sldworks;
using SolidWorks.Interop.swconst;
public static class ArmCad {
 static ISldWorks sw; static string root; static IModelDoc2 model;
 public static void Run(string folder,string mode) {
  root=folder;
  try { sw=(ISldWorks)Marshal.GetActiveObject("SldWorks.Application"); }
  catch {sw=(ISldWorks)Activator.CreateInstance(Type.GetTypeFromProgID("SldWorks.Application"));}
  sw.Visible=true; Console.WriteLine("SW="+sw.RevisionNumber());
  if(mode=="parts") {
   foreach(string n in new string[]{"arm.SLDASM","upper_arm.SLDPRT","forearm.SLDPRT","base.SLDPRT"}) CloseUnchanged(n);
   int error; bool ok=sw.RunMacro2(Path.Combine(root,"ArmParts.swb"),"","main",1,out error);
   Console.WriteLine("RunMacro2="+ok+" error="+error);
   if(!ok||error!=0)throw new Exception("RunMacro2 failed");
   if(File.Exists(Path.Combine(root,"cad_error.txt")))throw new Exception(File.ReadAllText(Path.Combine(root,"cad_error.txt")));
   if(!File.Exists(Path.Combine(root,"massprops_table.csv")))throw new Exception("Missing mass table");
  } else if(mode=="assembly") BuildAssembly();
  else if(mode=="pose") Pose();
  else throw new Exception("Unknown mode");
 }
 static void Pose() {
  model=(IModelDoc2)sw.GetOpenDocumentByName(Path.Combine(root,"arm.SLDASM"));
  if(model==null)throw new Exception("Open generated arm.SLDASM first");
  IAssemblyDoc a=(IAssemblyDoc)model;IComponent2 c1=null,c2=null;
  foreach(IComponent2 c in (object[])a.GetComponents(false)){if(c.Name2.Contains("upper_arm"))c1=c;if(c.Name2.Contains("forearm"))c2=c;}
  IMathUtility mu=(IMathUtility)sw.GetMathUtility();double q1=Math.PI/6,q12=-Math.PI/12;
  MathTransform t1=(MathTransform)mu.CreateTransform(new double[]{Math.Cos(q1),Math.Sin(q1),0,-Math.Sin(q1),Math.Cos(q1),0,0,0,1,0,0,0,1,0,0,0});
  bool ok1=c1.SetTransformAndSolve2(t1);
  MathTransform t2=(MathTransform)mu.CreateTransform(new double[]{Math.Cos(q12),Math.Sin(q12),0,-Math.Sin(q12),Math.Cos(q12),0,0,0,1,.25*Math.Cos(q1),.25*Math.Sin(q1),.01,1,0,0,0});
  bool ok2=c2.SetTransformAndSolve2(t2);model.ForceRebuild3(false);
  Console.WriteLine("Constrained rotate solve shoulder="+ok1+" elbow="+ok2);
  Console.WriteLine("Actual upper="+string.Join(",",(double[])c1.Transform2.ArrayData));
  Console.WriteLine("Actual fore="+string.Join(",",(double[])c2.Transform2.ArrayData));
  if(!ok1||!ok2)throw new Exception("Rotation solve failed");
  int er=0,wa=0;bool saved=model.Save3(1,ref er,ref wa);Console.WriteLine("Save posed assembly="+saved+" error="+er+" warn="+wa);
  model.ClearSelection2(true);model.ShowNamedView2("",7);model.ViewZoomtofit2();
 }
 static void CloseUnchanged(string name) {
  IModelDoc2 d=(IModelDoc2)sw.GetOpenDocumentByName(Path.Combine(root,name));
  if(d!=null){if(d.GetSaveFlag())throw new Exception("Unsaved changes in "+name);sw.CloseDoc(d.GetTitle());}
 }
 static IModelDoc2 OpenPart(string stem) {
  int err=0,warn=0; IModelDoc2 d=(IModelDoc2)sw.OpenDoc6(Path.Combine(root,stem+".SLDPRT"),1,1,"",ref err,ref warn);
  if(d==null||err!=0)throw new Exception("Open failed "+stem+" err="+err);return d;
 }
 static IFace2 Face(IModelDoc2 part,bool cylinder,double position) {
  IBody2 b=(IBody2)((object[])((IPartDoc)part).GetBodies2(0,false))[0];
  foreach(IFace2 f in (object[])b.GetFaces()){
   ISurface s=(ISurface)f.GetSurface();
   if(cylinder&&s.IsCylinder()){double[] p=(double[])s.CylinderParams;if(Math.Abs(p[0]-position)<1e-8)return f;}
   if(!cylinder&&s.IsPlane()){double[] p=(double[])s.PlaneParams;if(Math.Abs(Math.Abs(p[2])-1)<1e-8&&Math.Abs(p[5]-position)<1e-8)return f;}
  }throw new Exception("Requested face not found");
 }
 static void Mate(IAssemblyDoc assy,IComponent2 c1,IFace2 f1,IComponent2 c2,IFace2 f2,int type) {
  model.ClearSelection2(true); ISelectData data=(ISelectData)((ISelectionMgr)model.SelectionManager).CreateSelectData(); data.Mark=1;
  IEntity e1=(IEntity)c1.GetCorrespondingEntity(f1),e2=(IEntity)c2.GetCorrespondingEntity(f2);
  if(!e1.Select4(false,(SelectData)data)||!e2.Select4(true,(SelectData)data))throw new Exception("Face select failed");
  int error; IMate2 mate=assy.AddMate5(type,2,false,0,0,0,1,1,0,0,0,false,false,0,out error);
  Console.WriteLine("Mate type="+type+" error="+error+" created="+(mate!=null));
  if(mate==null||error!=(int)swAddMateError_e.swAddMateError_NoError)throw new Exception("Mate failed "+error);
 }
 static void BuildAssembly() {
  CloseUnchanged("arm.SLDASM");
  IModelDoc2 pb=OpenPart("base"),p1=OpenPart("upper_arm"),p2=OpenPart("forearm");
  string template=sw.GetUserPreferenceStringValue((int)swUserPreferenceStringValue_e.swDefaultTemplateAssembly);
  model=(IModelDoc2)sw.NewDocument(template,0,0,0);if(model==null)throw new Exception("Assembly template missing");
  IAssemblyDoc a=(IAssemblyDoc)model;
  IComponent2 cb=a.AddComponent5(pb.GetPathName(),0,"",false,"",0,0,-.015);
  IComponent2 c1=a.AddComponent5(p1.GetPathName(),0,"",false,"",0,0,0);
  IComponent2 c2=a.AddComponent5(p2.GetPathName(),0,"",false,"",.25,0,.01);
  if(cb==null||c1==null||c2==null)throw new Exception("Component insertion failed");
  IMathUtility math=(IMathUtility)sw.GetMathUtility();
  cb.Transform2=(MathTransform)math.CreateTransform(new double[]{1,0,0,0,1,0,0,0,1,0,0,-.015,1,0,0,0});
  c1.Transform2=(MathTransform)math.CreateTransform(new double[]{1,0,0,0,1,0,0,0,1,0,0,0,1,0,0,0});
  c2.Transform2=(MathTransform)math.CreateTransform(new double[]{1,0,0,0,1,0,0,0,1,.25,0,.01,1,0,0,0});
  if(!cb.IsFixed()){model.ClearSelection2(true);cb.Select4(false,null,false);a.FixComponent();}
  Mate(a,cb,Face(pb,true,0),c1,Face(p1,true,0),(int)swMateType_e.swMateCONCENTRIC);
  Mate(a,cb,Face(pb,false,.01),c1,Face(p1,false,-.005),(int)swMateType_e.swMateCOINCIDENT);
  Mate(a,c1,Face(p1,true,.25),c2,Face(p2,true,0),(int)swMateType_e.swMateCONCENTRIC);
  Mate(a,c1,Face(p1,false,.005),c2,Face(p2,false,-.005),(int)swMateType_e.swMateCOINCIDENT);
  model.ClearSelection2(true); model.ForceRebuild3(false);
  Console.WriteLine("Fixed base="+cb.IsFixed()+" arm1 constrained="+c1.GetConstrainedStatus()+" arm2 constrained="+c2.GetConstrainedStatus());
  Console.WriteLine("Forearm transform="+string.Join(",",(double[])c2.Transform2.ArrayData));
  int er=0,wa=0;bool saved=model.Extension.SaveAs(Path.Combine(root,"arm.SLDASM"),0,1,null,ref er,ref wa);
  Console.WriteLine("Save assembly="+saved+" err="+er+" warn="+wa);
  if(!saved||er!=0)throw new Exception("Assembly save failed");
  model.ShowNamedView2("",7);model.ViewZoomtofit2();
  Console.WriteLine("ASSEMBLY_STATUS=PASS; four unlocked concentric/coincident mates; base fixed");
 }
}
