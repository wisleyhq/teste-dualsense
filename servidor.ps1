# Serve so a pagina de teste, e so para este computador (localhost).
param([switch]$SemNavegador)
$url = 'http://localhost:8765/'
$pagina = Join-Path $PSScriptRoot 'index.html'
function Open-Pagina {
  if ($SemNavegador) { return }
  foreach ($n in 'chrome.exe', 'msedge.exe') {
    foreach ($raiz in 'HKCU:', 'HKLM:') {
      $exe = (Get-ItemProperty "$raiz\Software\Microsoft\Windows\CurrentVersion\App Paths\$n" -ErrorAction SilentlyContinue).'(default)'
      if ($exe) { Start-Process $exe $url; return }
    }
  }
  Write-Host "Abra no Chrome ou no Edge: $url"
}
$srv = New-Object Net.HttpListener
$srv.Prefixes.Add($url)
try { $srv.Start() } catch {
  # Se a pagina ja estiver sendo servida por outra janela, so abre o navegador.
  try { $ja = (Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 3).Content -match 'Teste de Controles' } catch { $ja = $false }
  if ($ja) { Open-Pagina; exit }
  Write-Host "Nao consegui usar a porta 8765: $_"; Read-Host 'Enter para sair'; exit 1
}
Write-Host "Teste de Controles em $url"
Write-Host 'Deixe esta janela aberta durante o teste. Feche para encerrar.'
Open-Pagina
while ($srv.IsListening) {
  $c = $srv.GetContext()
  try {
    if ($c.Request.Url.AbsolutePath -eq '/') {
      $b = [IO.File]::ReadAllBytes($pagina)
      $c.Response.ContentType = 'text/html; charset=utf-8'
      $c.Response.Headers.Add('Cache-Control', 'no-store')
      $c.Response.ContentLength64 = $b.Length
      $c.Response.OutputStream.Write($b, 0, $b.Length)
    } else { $c.Response.StatusCode = 404 }
    $c.Response.Close()
  } catch { Write-Host "Erro: $_" }
}
