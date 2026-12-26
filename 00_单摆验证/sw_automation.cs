using System;
using System.IO;
using System.Runtime.InteropServices;
using SolidWorks.Interop.sldworks;
using SolidWorks.Interop.swconst;
public static class LinkAutomation {
 public static void Run(string root,string mode) {
  ISldWorks sw;
  try { sw=(ISldWorks)Marshal.GetActiveObject("SldWorks.Application"); }
  catch { sw=(ISldWorks)Activator.CreateInstance(Type.GetTypeFromProgID("SldWorks.Application")); }
  Console.WriteLine("COM typed connection created");
  sw.Visible=true;
  Console.WriteLine("revision="+sw.RevisionNumber());
  if(mode=="verify") {
   int er=0,wa=0;
   IModelDoc2 doc=(IModelDoc2)sw.OpenDoc6(Path.Combine(root,"link.SLDPRT"),1,3,"",ref er,ref wa);
   if(doc==null||er!=0) throw new Exception("Read-back OpenDoc6 failed "+er);
   Console.WriteLine("READBACK path="+doc.GetPathName()+" errors="+er+" warnings="+wa);
   IPartDoc pd=(IPartDoc)doc;
   object[] bodies=(object[])pd.GetBodies2(0,false);
   if(bodies==null||bodies.Length!=1) throw new Exception("Expected exactly one solid body");
   IBody2 body=(IBody2)bodies[0]; double[] bounds=new double[6];
   for(int k=0;k<6;k++) {
    double x,y,z; double[] dir={0,0,0}; dir[k/2]=(k%2==0)?-1:1;
    if(!body.GetExtremePoint(dir[0],dir[1],dir[2],out x,out y,out z)) throw new Exception("Extreme point failed");
    bounds[k]=new double[]{x,y,z}[k/2];
   }
   Console.WriteLine("Exact extents m: "+string.Join(",",bounds));
   double[] expected={-.02,.22,-.015,.015,-.005,.005};
   for(int k=0;k<6;k++) if(Math.Abs(bounds[k]-expected[k])>1e-9) throw new Exception("Geometry extent mismatch");
   int holes=0; double[] hx=new double[2];
   foreach(IFace2 face in (object[])body.GetFaces()) {
    ISurface surf=(ISurface)face.GetSurface();
    if(surf.IsCylinder()) {
     double[] p=(double[])surf.CylinderParams;
     Console.WriteLine("Cylinder originXYZ,axisXYZ,radius m: "+string.Join(",",p));
     if(Math.Abs(p[6]-.004)>1e-9||Math.Abs(p[3])>1e-9||Math.Abs(p[4])>1e-9||Math.Abs(Math.Abs(p[5])-1)>1e-9||Math.Abs(p[1])>1e-9) throw new Exception("Hole radius/axis mismatch");
     if(holes<2)hx[holes]=p[0]; holes++;
    }
   }
   Array.Sort(hx);
   if(holes!=2||Math.Abs(hx[0])>1e-9||Math.Abs(hx[1]-.2)>1e-9) throw new Exception("Hole center mismatch");
   string db=""; string material=pd.GetMaterialPropertyName2("",out db);
   IMassProperty mp=(IMassProperty)doc.Extension.CreateMassProperty(); mp.UseSystemUnits=true;
   Console.WriteLine("Material="+material+" db="+db+" density="+mp.Density+" kg/m^3");
   Console.WriteLine("Read-back mass="+mp.Mass+" kg; COM="+string.Join(",",(double[])mp.CenterOfMass));
   if(!material.Contains("6061")||Math.Abs(mp.Density-2700)>1e-9) throw new Exception("Material mismatch");
   Console.WriteLine("STATUS=PASS: saved native part extents, two D8 holes at x=0/0.2, Z axes, material and density");
   return;
  }
  if(mode=="inspect") {
   IModelDoc2 doc=(IModelDoc2)sw.ActiveDoc;
   for(IFeature f=(IFeature)doc.FirstFeature();f!=null;f=(IFeature)f.GetNextFeature()) {
    Console.WriteLine(f.Name+" type="+f.GetTypeName2());
    if(f.GetTypeName2()=="ProfileFeature") {
     ISketch sk=(ISketch)f.GetSpecificFeature2(); object[] seg=(object[])sk.GetSketchSegments();
     Console.WriteLine("Segments="+(seg==null?0:seg.Length));
     if(seg!=null) foreach(ISketchSegment s in seg) {
      Console.WriteLine(" type="+s.GetType()+" length="+s.GetLength());
      if(s.GetType()==0) { ISketchLine l=(ISketchLine)s; ISketchPoint a=(ISketchPoint)l.GetStartPoint2(),b=(ISketchPoint)l.GetEndPoint2(); Console.WriteLine(" from="+a.X+","+a.Y+","+a.Z+" to="+b.X+","+b.Y+","+b.Z); }
     }
    }
   }
   return;
  }
  if(mode=="macro") {
   IModelDoc2 existing=(IModelDoc2)sw.GetOpenDocumentByName(Path.Combine(root,"link.SLDPRT"));
   if(existing!=null) {
    if(existing.GetSaveFlag()) throw new Exception("link.SLDPRT has unsaved changes; refusing to close it");
    sw.CloseDoc(existing.GetTitle());
    Console.WriteLine("Closed unchanged generated link.SLDPRT before regeneration.");
   }
   int err;
   bool ok=sw.RunMacro2(Path.Combine(root,"LinkBuilder.swb"),"","main",1,out err);
   Console.WriteLine("RunMacro2 returned="+ok+"; swRunMacroError="+err);
   File.AppendAllText(Path.Combine(root,"LOG.md"),"\nRunMacro2(LinkBuilder.swb, empty module, main, unload)="+ok+"; error="+err+"\n");
   if(!ok) throw new Exception("External RunMacro2 failed with error "+err);
   if(File.Exists(Path.Combine(root,"sw_macro_error.txt"))) throw new Exception(File.ReadAllText(Path.Combine(root,"sw_macro_error.txt")));
   if(!File.Exists(Path.Combine(root,"sw_massprops.txt"))) throw new Exception("Macro returned without mass-property output");
   return;
  }
  Console.WriteLine("Default part="+sw.GetUserPreferenceStringValue((int)swUserPreferenceStringValue_e.swDefaultTemplatePart));
  foreach (string p in (object[])sw.GetMaterialDatabases()) Console.WriteLine("MaterialDB="+p);
  foreach (string n in Enum.GetNames(typeof(swMassPropertyMoment_e))) Console.WriteLine(n+"="+(int)Enum.Parse(typeof(swMassPropertyMoment_e),n));
  foreach(var m in typeof(ISldWorks).GetMethods()) if(m.Name.Contains("Macro")) Console.WriteLine(m);
 }
}
