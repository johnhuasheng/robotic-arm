Option Explicit

' All geometry uses metres. Import this module into a SolidWorks VBA macro.
' The identical SWB source is executed externally by run_sw.ps1.
Sub main()
    Dim sw As Object, doc As Object, feat As Object, plane As Object
    Dim sk As Object, sm As Object, xf As Object
    Dim boss As Object, part As Object, mp As Object, xml As Object, node As Object
    Dim root As String, db As Variant, dbs As Variant, matName As String, matDB As String
    Dim arr As Variant, cm As Variant, ic As Variant, ip As Variant, v As Variant
    Dim f As Integer, lf As Integer, i As Integer, errN As Long, warnN As Long
    Dim ok As Boolean, found As Boolean, x As Double, y As Double, rho As Double
    On Error GoTo Failed
    Set sw = Application.SldWorks
    root = sw.GetCurrentMacroPathFolder()
    lf = FreeFile
    Open root & "\LOG.md" For Append As #lf
    Print #lf, ""
    Print #lf, "### SolidWorks macro main actual execution: " & Now
    Print #lf, "Creating new part, XY sketch and mid-plane extrusion; all lengths in m."
    Set doc = sw.NewDocument(sw.GetUserPreferenceStringValue(8), 0, 0, 0)
    If doc Is Nothing Then Err.Raise 1001, , "NewDocument failed: part template unavailable"
    Set feat = doc.FirstFeature
    found = False
    Do While Not feat Is Nothing
        If feat.GetTypeName2() = "RefPlane" Then
            Set plane = feat.GetSpecificFeature2()
            arr = plane.Transform.ArrayData
            Print #lf, "Traversed RefPlane normal=" & arr(6) & "," & arr(7) & "," & arr(8)
            If Abs(arr(6)) < 0.00000001 And Abs(arr(7)) < 0.00000001 And Abs(Abs(arr(8)) - 1) < 0.00000001 Then
                If Abs(arr(11)) < 0.00000001 Then
                    ok = feat.Select2(False, 0)
                    found = ok
                    Exit Do
                End If
            End If
        End If
        Set feat = feat.GetNextFeature()
    Loop
    If Not found Then Err.Raise 1002, , "No XY reference plane found by feature traversal"
    Set sm = doc.SketchManager
    sm.InsertSketch True
    Set sk = sm.ActiveSketch
    Set xf = sk.ModelToSketchTransform
    sm.AddToDB = True
    ' Reject a rotated sketch coordinate system, rather than guessing orientation.
    arr = xf.ArrayData
    If Abs(arr(0) - 1#) > 0.00000001 Or Abs(arr(4) - 1#) > 0.00000001 Or Abs(arr(8) - 1#) > 0.00000001 Then Err.Raise 1009, , "XY sketch axes not aligned with model axes"
    sm.CreateCornerRectangle -0.02, -0.015, 0#, 0.22, 0.015, 0#
    sm.CreateCircleByRadius 0#, 0#, 0#, 0.004
    sm.CreateCircleByRadius 0.2, 0#, 0#, 0.004
    sm.AddToDB = False
    sm.InsertSketch True
    Print #lf, "Sketch creation completed."
    Set feat = doc.FirstFeature
    Do While Not feat Is Nothing
        If feat.GetTypeName2() = "ProfileFeature" Then Exit Do
        Set feat = feat.GetNextFeature()
    Loop
    If feat Is Nothing Then Err.Raise 1008, , "Sketch feature not found"
    doc.ClearSelection2 True
    ok = feat.Select2(False, 0)
    Set boss = doc.FeatureManager.FeatureExtrusion2(True, False, False, 6, 0, 0.01, 0#, False, False, False, False, 0#, 0#, False, False, False, False, True, True, True, 0, 0#, False)
    If boss Is Nothing Then Err.Raise 1003, , "Mid-plane extrusion with through holes failed"
    Print #lf, "Extrusion completed."
    boss.Name = "Link_240x30x10_2xD8"
    Set part = doc
    dbs = sw.GetMaterialDatabases()
    found = False
    For Each db In dbs
        Set xml = CreateObject("MSXML2.DOMDocument.6.0")
        xml.async = False
        If xml.Load(CStr(db)) Then
            For Each node In xml.selectNodes("//material")
                matName = node.getAttribute("name")
                If InStr(matName, "6061") > 0 And InStr(matName, "-O") = 0 And InStr(matName, "-T") = 0 Then
                    rho = CDbl(node.selectSingleNode("physicalproperties/DENS").getAttribute("value"))
                    If Abs(rho - 2700#) < 0.000001 Then
                        matDB = CStr(db)
                        part.SetMaterialPropertyName2 "", matDB, matName
                        Dim actualDB As String, actualName As String
                        actualName = part.GetMaterialPropertyName2("", actualDB)
                        found = (actualName = matName)
                        Print #lf, "Material 6061 assignment readback match=" & found & "; database=" & actualDB
                        If found Then Exit For
                    End If
                End If
            Next node
        Else
            Print #lf, "Material XML load failed: " & CStr(db)
        End If
        If found Then Exit For
    Next db
    If Not found Then Err.Raise 1004, , "6061 material assignment FAILED; not ignored"
    doc.ForceRebuild3 False
    Set mp = doc.Extension.CreateMassProperty()
    mp.UseSystemUnits = True
    If Abs(mp.Density - 2700#) > 0.000001 Then Err.Raise 1005, , "Assigned material density is not 2700 kg/m^3"
    cm = mp.CenterOfMass
    ic = mp.GetMomentOfInertia(0)
    ip = mp.GetMomentOfInertia(1)
    doc.ClearSelection2 True
    ok = doc.Extension.SaveAs(root & "\link.SLDPRT", 0, 1, Nothing, errN, warnN)
    Print #lf, "Save SLDPRT=" & ok & "; errors=" & errN & "; warnings=" & warnN
    If Not ok Or errN <> 0 Then Err.Raise 1006, , "SLDPRT save failed"
    ok = doc.Extension.SaveAs(root & "\link.STEP", 0, 1, Nothing, errN, warnN)
    Print #lf, "Export STEP=" & ok & "; errors=" & errN & "; warnings=" & warnN
    If Not ok Or errN <> 0 Then Err.Raise 1007, , "STEP export failed"
    f = FreeFile
    Open root & "\sw_massprops.txt" For Output As #f
    Print #f, "status=SUCCESS"
    Print #f, "source=SolidWorks IMassProperty; UseSystemUnits=True"
    Print #f, "revision=" & sw.RevisionNumber()
    Print #f, "material=" & actualName
    Print #f, "material_database=" & actualDB
    Print #f, "density_kg_m3=" & CStr(mp.Density)
    Print #f, "mass_kg=" & CStr(mp.Mass)
    Print #f, "volume_m3=" & CStr(mp.Volume)
    For i = 0 To 2
        Print #f, "com_" & CStr(i) & "_m=" & CStr(cm(i))
    Next i
    Print #f, "inertia_order=Lxx,Lxy,Lxz,Lyx,Lyy,Lyz,Lzx,Lzy,Lzz"
    Print #f, "inertia_com_frame=origin at COM; axes parallel to part XYZ; GetMomentOfInertia(0)"
    Print #f, "inertia_origin_frame=part origin at hole1 mid-plane; GetMomentOfInertia(1)"
    For i = 0 To 8
        Print #f, "Icom_" & CStr(i) & "_kg_m2=" & CStr(ic(i))
        Print #f, "Iorigin_" & CStr(i) & "_kg_m2=" & CStr(ip(i))
    Next i
    Close #f
    doc.ShowNamedView2 "", 7
    doc.ViewZoomtofit2
    Print #lf, "Macro SUCCESS. Material density, both saves and mass-property readback verified."
    Close #lf
    Exit Sub
Failed:
    errN = Err.Number
    Dim msg As String
    msg = Err.Description
    On Error Resume Next
    If Not sm Is Nothing Then sm.AddToDB = False
    Print #lf, "Macro FAILED: " & CStr(errN) & "; " & msg
    Close #lf
    f = FreeFile
    Open root & "\sw_macro_error.txt" For Output As #f
    Print #f, "Error=" & CStr(errN) & "; " & msg
    Close #f
    If Not doc Is Nothing Then sw.CloseDoc doc.GetTitle()
End Sub
