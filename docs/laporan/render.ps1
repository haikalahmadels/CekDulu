# Ekspor .docx ke PDF lewat Microsoft Word (untuk cek tampilan). Pakai: render.ps1 in.docx out.pdf
param($In, $Out)
$w = New-Object -ComObject Word.Application
$w.Visible = $false
try { $d = $w.Documents.Open((Resolve-Path $In).Path, $false, $true); $d.ExportAsFixedFormat($Out, 17); "pages: " + $d.ComputeStatistics(2); $d.Close(0) } finally { $w.Quit() }
