# Enkel lokal webserver for build\web. Åpne http://localhost:8087 etter start.
# Stopp med Ctrl+C eller ved å lukke vinduet.
param([int]$Port = 8087)

$rot = Join-Path (Split-Path $PSScriptRoot -Parent) "build\web"
$typer = @{ ".html" = "text/html; charset=utf-8"; ".js" = "text/javascript"; ".wasm" = "application/wasm"; ".png" = "image/png"; ".pck" = "application/octet-stream" }
$lytter = New-Object System.Net.HttpListener
$lytter.Prefixes.Add("http://localhost:$Port/")
$lytter.Start()
Write-Host "Spillet: http://localhost:$Port"

while ($lytter.IsListening) {
    $kall = $lytter.GetContext()
    try {
        $navn = [Uri]::UnescapeDataString($kall.Request.Url.AbsolutePath.TrimStart('/'))
        if ($navn -eq "") { $navn = "index.html" }
        $fil = [IO.Path]::GetFullPath((Join-Path $rot $navn))
        if ($fil.StartsWith($rot) -and (Test-Path $fil -PathType Leaf)) {
            $innhold = [IO.File]::ReadAllBytes($fil)
            $type = $typer[[IO.Path]::GetExtension($fil)]
            if ($type) { $kall.Response.ContentType = $type }
            $kall.Response.Headers.Add("Cache-Control", "no-store")
            $kall.Response.ContentLength64 = $innhold.Length
            $kall.Response.OutputStream.Write($innhold, 0, $innhold.Length)
        } else {
            $kall.Response.StatusCode = 404
        }
        $kall.Response.Close()
    } catch {
        Write-Host $_.Exception.Message
    }
}
