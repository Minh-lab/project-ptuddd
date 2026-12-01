# Mở báo cáo bằng WPS, cập nhật mục lục và số trang, lưu DOCX rồi xuất PDF.
# Chạy: powershell -ExecutionPolicy Bypass -File export_pdf.ps1 <đường-dẫn.docx>
param([Parameter(Mandatory = $true)][string]$DocxPath, [string]$PdfPath)

$ErrorActionPreference = 'Stop'
$docx = (Resolve-Path $DocxPath).Path
$pdf = if ($PdfPath) { [System.IO.Path]::GetFullPath($PdfPath) } else { [System.IO.Path]::ChangeExtension($docx, '.pdf') }

$app = New-Object -ComObject KWps.Application
$openBefore = $app.Documents.Count
$doc = $null
try {
    $doc = $app.Documents.Open($docx)
    if ($doc.TablesOfContents.Count -gt 0) {
        $doc.TablesOfContents.Item(1).Update()
    }
    $doc.Fields.Update() | Out-Null
    $doc.Repaginate()
    if ($doc.TablesOfContents.Count -gt 0) {
        $doc.TablesOfContents.Item(1).UpdatePageNumbers()
    }
    $doc.Save()
    $doc.ExportAsFixedFormat($pdf, 17)
    "Trang: $($doc.ComputeStatistics(2))"
    "PDF: $pdf"
}
finally {
    if ($doc) { $doc.Close(0) }
    # Chỉ đóng WPS nếu trước đó không có tài liệu nào đang mở.
    if ($openBefore -eq 0 -and $app.Documents.Count -eq 0) { $app.Quit() }
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($app) | Out-Null
}
