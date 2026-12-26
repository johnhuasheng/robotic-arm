Option Explicit
Dim root As String, sw As Object, lf As Integer, cf As Integer
Sub main()
 On Error GoTo Failed
 Set sw = Application.SldWorks
 root = sw.GetCurrentMacroPathFolder()
 lf = FreeFile
 Open root & "\LOG.md" For Append As #lf
 Print #lf, ""
 Print #lf, "### ArmParts main actual run " & Now
 cf = FreeFile
 Open root & "\massprops_table.csv" For Output As #cf
 Print #cf, "part,pitch_m,density_kg_m3,mass_kg,volume_m3,com_x_m,com_y_m,com_z_m,Ixx_kg_m2,Ixy_kg_m2,Ixz_kg_m2,Iyx_kg_m2,Iyy_kg_m2,Iyz_kg_m2,Izx_kg_m2,Izy_kg_m2,Izz_kg_m2"
 BuildPart "upper_arm", 0.25, False
 BuildPart "forearm", 0.2, False
 BuildPart "base", 0#, True
 Close #cf
 Print #lf, "PARTS_STATUS=PASS"
 Close #lf
 Exit Sub
Failed:
 Dim msg As String, en As Long, ef As Integer
 en = Err.Number: msg = Err.Description
 On Error Resume Next
 Print #lf, "PARTS_FAILED " & CStr(en) & ": " & msg
 Close #cf: Close #lf
 ef = FreeFile
 Open root & "\cad_error.txt" For Output As #ef
 Print #ef, CStr(en) & ": " & msg
 Close #ef
End Sub

Sub BuildPart(stem As String, pitch As Double, isBase As Boolean)
 Dim doc As Object, feat As Object, plane As Object, sm As Object, sk As Object, boss As Object
 Dim part As Object, mp As Object, arr As Variant, c As Variant, inertia As Variant
 Dim ok As Boolean, found As Boolean, en As Long, wn As Long, thickness As Double, i As Integer
 Set doc = sw.NewDocument(sw.GetUserPreferenceStringValue(8), 0, 0, 0)
 If doc Is Nothing Then Err.Raise 2001, , "NewDocument failed"
 Set feat = doc.FirstFeature
 found = False
 Do While Not feat Is Nothing
  If feat.GetTypeName2() = "RefPlane" Then
   Set plane = feat.GetSpecificFeature2()
   arr = plane.Transform.ArrayData
   If Abs(arr(6)) < 0.00000001 And Abs(arr(7)) < 0.00000001 And Abs(Abs(arr(8)) - 1#) < 0.00000001 And Abs(arr(11)) < 0.00000001 Then
    found = feat.Select2(False, 0): Exit Do
   End If
  End If
  Set feat = feat.GetNextFeature()
 Loop
 If Not found Then Err.Raise 2002, , "XY RefPlane not found"
 Set sm = doc.SketchManager
 sm.InsertSketch True
 Set sk = sm.ActiveSketch
 arr = sk.ModelToSketchTransform.ArrayData
 If Abs(arr(0) - 1#) > 0.00000001 Or Abs(arr(4) - 1#) > 0.00000001 Or Abs(arr(8) - 1#) > 0.00000001 Then Err.Raise 2003, , "Sketch not aligned with model XYZ"
 sm.AddToDB = True
 If isBase Then
  sm.CreateCornerRectangle -0.02, -0.14, 0#, 0.02, 0.02, 0#
  thickness = 0.02
 Else
  sm.CreateCornerRectangle -0.02, -0.015, 0#, pitch + 0.02, 0.015, 0#
  thickness = 0.01
 End If
 sm.CreateCircleByRadius 0#, 0#, 0#, 0.004
 If Not isBase Then sm.CreateCircleByRadius pitch, 0#, 0#, 0.004
 sm.AddToDB = False
 sm.InsertSketch True
 Set feat = doc.FirstFeature
 Do While Not feat Is Nothing
  If feat.GetTypeName2() = "ProfileFeature" Then Exit Do
  Set feat = feat.GetNextFeature()
 Loop
 doc.ClearSelection2 True
 If feat Is Nothing Then Err.Raise 2004, , "ProfileFeature missing"
 ok = feat.Select2(False, 0)
 Set boss = doc.FeatureManager.FeatureExtrusion2(True, False, False, 6, 0, thickness, 0#, False, False, False, False, 0#, 0#, False, False, False, False, True, True, True, 0, 0#, False)
 If boss Is Nothing Then Err.Raise 2005, , "Extrusion failed"
 boss.Name = stem & "_D8"
 Assign6061 doc
 doc.ForceRebuild3 False
 Set mp = doc.Extension.CreateMassProperty()
 mp.UseSystemUnits = True
 If Abs(mp.Density - 2700#) > 0.000001 Then Err.Raise 2006, , "Density is not 2700"
 c = mp.CenterOfMass: inertia = mp.GetMomentOfInertia(0)
 doc.ClearSelection2 True
 ok = doc.Extension.SaveAs(root & "\" & stem & ".SLDPRT", 0, 1, Nothing, en, wn)
 Print #lf, stem & " SLDPRT=" & ok & " errors=" & en & " warnings=" & wn
 If Not ok Or en <> 0 Then Err.Raise 2007, , "Part save failed"
 ok = doc.Extension.SaveAs(root & "\" & stem & ".STEP", 0, 1, Nothing, en, wn)
 Print #lf, stem & " STEP=" & ok & " errors=" & en & " warnings=" & wn
 If Not ok Or en <> 0 Then Err.Raise 2008, , "STEP save failed"
 Dim row As String
 row = stem & "," & CStr(pitch) & "," & CStr(mp.Density) & "," & CStr(mp.Mass) & "," & CStr(mp.Volume)
 For i = 0 To 2: row = row & "," & CStr(c(i)): Next i
 For i = 0 To 8: row = row & "," & CStr(inertia(i)): Next i
 Print #cf, row
 sw.CloseDoc doc.GetTitle()
End Sub

Sub Assign6061(doc As Object)
 Dim dbs As Variant, db As Variant, xml As Object, node As Object, material As String
 Dim part As Object, found As Boolean, actual As String, actualDB As String
 Set part = doc: found = False
 dbs = sw.GetMaterialDatabases()
 For Each db In dbs
  Set xml = CreateObject("MSXML2.DOMDocument.6.0"): xml.async = False
  If xml.Load(CStr(db)) Then
   For Each node In xml.selectNodes("//material")
    material = node.getAttribute("name")
    If InStr(material, "6061") > 0 And InStr(material, "-O") = 0 And InStr(material, "-T") = 0 Then
     If Abs(CDbl(node.selectSingleNode("physicalproperties/DENS").getAttribute("value")) - 2700#) < 0.000001 Then
      part.SetMaterialPropertyName2 "", CStr(db), material
      actual = part.GetMaterialPropertyName2("", actualDB)
      found = (actual = material)
      If found Then Exit For
     End If
    End If
   Next node
  End If
  If found Then Exit For
 Next db
 Print #lf, "6061 material assignment readback=" & found
 If Not found Then Err.Raise 2009, , "6061 assignment failed"
End Sub
