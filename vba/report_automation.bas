Attribute VB_Name = "Module1"
Option Explicit

Sub GenerateReport()

    Dim ws As Worksheet
    Dim reportPath As String

    On Error GoTo ErrorHandler

    Set ws = ThisWorkbook.Worksheets("report_control")

    ws.Range("F5").Value = "Refreshing Data"

    RefreshData

    ws.Range("F5").Value = "Validating Report"

    If Not ValidateReport() Then
        ws.Range("F5").Value = "Validation Failed"
        Exit Sub
    End If

    ws.Range("F5").Value = "Generating Report"

    reportPath = ExportReport()

    ws.Range("F5").Value = "Report Generated"

    MsgBox "Report successfully generated:" & vbCrLf & _
        reportPath, vbInformation

    Exit Sub

ErrorHandler:

    If Not ws Is Nothing Then
        ws.Range("F5").Value = "Runtime Error"
    End If

    MsgBox "Report generation failed: " & _
        Err.Description, vbCritical

End Sub

Sub RefreshData()

    Dim ws As Worksheet
    Dim tbl As ListObject
    Dim pt As PivotTable
    Dim queryCount As Long

    ' Refresh Power Query tables
    For Each ws In ThisWorkbook.Worksheets
        For Each tbl In ws.ListObjects

            If tbl.SourceType = xlSrcQuery Then

                If Not tbl.QueryTable.Refresh(BackgroundQuery:=False) Then
                    Err.Raise vbObjectError + 1001, "RefreshData", _
                        "Query refresh failed: " & tbl.Name
                End If

                queryCount = queryCount + 1

            End If

        Next tbl
    Next ws

    ' Ensure at least one query was refreshed
    If queryCount = 0 Then
        Err.Raise vbObjectError + 1002, "RefreshData", _
            "No query tables found."
    End If

    ' Refresh PivotTables
    For Each ws In ThisWorkbook.Worksheets
        For Each pt In ws.PivotTables

            If Not pt.RefreshTable Then
                Err.Raise vbObjectError + 1003, "RefreshData", _
                    "PivotTable refresh failed: " & pt.Name
            End If

        Next pt
    Next ws

    ' Recalculate worksheet formulas
    Application.Calculate

    ' Record successful refresh timestamp
    ThisWorkbook.Worksheets("report_control").Range("F3").Value = Now

End Sub

Function ValidateReport() As Boolean

    Dim ws As Worksheet
    Dim cell As Range
    Dim totalProducts As Long
    Dim criticalCount As Long
    Dim warningCount As Long
    Dim normalCount As Long

    Set ws = ThisWorkbook.Worksheets("report_control")

    ValidateReport = False

    ' 1. Validate summary values
    For Each cell In ws.Range("F8:F13")

        If IsError(cell.Value) Then
            MsgBox "Validation Failed: Calculation error.", vbExclamation
            Exit Function
        End If

        If IsEmpty(cell.Value) Or Not IsNumeric(cell.Value) Then
            MsgBox "Validation Failed: Missing or nonnumeric count.", vbExclamation
            Exit Function
        End If

        If cell.Value < 0 Or cell.Value <> Fix(cell.Value) Then
            MsgBox "Validation Failed: Invalid count.", vbExclamation
            Exit Function
        End If

    Next cell

    ' 2. Check that products exist
    totalProducts = ws.Range("F8").Value

    If totalProducts <= 0 Then
        MsgBox "Validation Failed: No products found.", vbExclamation
        Exit Function
    End If

    ' 3. Check for configuration errors
    If ws.Range("F12").Value > 0 Then
        MsgBox "Validation Failed: Configuration errors detected.", vbExclamation
        Exit Function
    End If

    ' 4. Check for insufficient data
    If ws.Range("F13").Value > 0 Then
        MsgBox "Validation Failed: Insufficient data detected.", vbExclamation
        Exit Function
    End If

    ' 5. Reconcile classification counts
    criticalCount = ws.Range("F9").Value
    warningCount = ws.Range("F10").Value
    normalCount = ws.Range("F11").Value

    If totalProducts <> criticalCount + warningCount + normalCount Then
        MsgBox "Validation Failed: Classification counts do not reconcile.", vbExclamation
        Exit Function
    End If

    ' All validation checks passed
    ValidateReport = True

End Function
Sub RefreshDataOnly()

    Dim ws As Worksheet

    On Error GoTo ErrorHandler

    Set ws = ThisWorkbook.Worksheets("report_control")

    ws.Range("F5").Value = "Refreshing Data"

    RefreshData

    ws.Range("F5").Value = "Data Refreshed"

    Exit Sub

ErrorHandler:

    If Not ws Is Nothing Then
        ws.Range("F5").Value = "Refresh Failed"
    End If

    MsgBox "Refresh failed: " & Err.Description, vbCritical

End Sub

Function ExportReport() As String

    Dim folderPath As String
    Dim filePath As String
    Dim errorNumber As Long
    Dim errorMessage As String

    On Error GoTo ErrorHandler

    ' Ensure workbook has been saved
    If ThisWorkbook.Path = "" Then
        Err.Raise vbObjectError + 1004, "ExportReport", _
            "Save the workbook before generating a report."
    End If

    ' Define output directory
    folderPath = "C:\Users\admin\Projects\cfpb-financial-complaint-analysis\reports\generated"

    ' Create directory if it does not exist
    If Dir(folderPath, vbDirectory) = "" Then
        MkDir folderPath
    End If

    ' Construct timestamped filename
    filePath = folderPath & "\CFPB_Report_" & _
               Format(Now, "yyyy-mm-dd_hhnnss") & ".pdf"

    ' Prevent accidental overwriting
    If Dir(filePath) <> "" Then
        Err.Raise vbObjectError + 1005, "ExportReport", _
            "Report filename already exists."
    End If

    ' Select report worksheets
    ThisWorkbook.Activate

    ThisWorkbook.Worksheets( _
        Array("Dashboard", "exception_monitor")).Select

    ' Export selected worksheets into one PDF
    ActiveSheet.ExportAsFixedFormat _
        Type:=xlTypePDF, _
        Filename:=filePath, _
        Quality:=xlQualityStandard, _
        IncludeDocProperties:=True, _
        IgnorePrintAreas:=False, _
        OpenAfterPublish:=False

    ' Return to control worksheet and ungroup sheets
    ThisWorkbook.Worksheets("report_control").Select

    ' Record successful report generation
    ThisWorkbook.Worksheets("report_control").Range("F4").Value = Now

    ' Return generated file path
    ExportReport = filePath

    Exit Function

ErrorHandler:

    errorNumber = Err.Number
    errorMessage = Err.Description

    On Error Resume Next
    ThisWorkbook.Worksheets("report_control").Select
    On Error GoTo 0

    Err.Raise errorNumber, "ExportReport", errorMessage

End Function

