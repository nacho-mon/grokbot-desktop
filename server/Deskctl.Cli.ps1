#requires -Version 5.1
function ConvertFrom-DeskctlCliArguments {
    param([string[]]$Arguments)

    if (-not $Arguments -or $Arguments.Count -eq 0) {
        return @{ Command = 'help' }
    }

    $cmd = $Arguments[0].ToLowerInvariant()
    $a = @($Arguments | Select-Object -Skip 1)

    switch ($cmd) {
        'on'  { return @{ Command = 'switch_ui_only' } }
        'off' { return @{ Command = 'switch_ui_only' } }
        'stop' { return @{ Command = 'stop' } }
        'help' { return @{ Command = 'help' } }
        'status' {
            return @{ Command = 'request'; Route = '/status'; Method = 'GET'; Body = $null }
        }
        'screenshot' {
            $body = @{}
            for ($i = 0; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--monitor' -and ($i + 1) -lt $a.Count) { $body.monitor = $a[++$i] }
                elseif ($a[$i] -eq '--max-width' -and ($i + 1) -lt $a.Count) { $body.maxWidth = $a[++$i] }
                elseif ($a[$i] -eq '--format' -and ($i + 1) -lt $a.Count) { $body.format = $a[++$i].ToLowerInvariant() }
                elseif ($a[$i] -eq '--quality' -and ($i + 1) -lt $a.Count) { $body.quality = $a[++$i] }
                elseif ($a[$i] -eq '--window' -and ($i + 1) -lt $a.Count) { $body.window = $a[++$i].ToLowerInvariant() }
                elseif ($a[$i] -eq '--hwnd' -and ($i + 1) -lt $a.Count) { $body.hwnd = $a[++$i] }
                elseif ($a[$i] -eq '--full') { $body.full = $true }
                elseif ($a[$i] -eq '--rect' -and ($i + 1) -lt $a.Count) {
                    $rp = @($a[++$i] -split ',')
                    if ($rp.Count -ne 4) { return @{ Command = 'usage' } }
                    $body.rect = @{ x = $rp[0].Trim(); y = $rp[1].Trim(); width = $rp[2].Trim(); height = $rp[3].Trim() }
                }
                else { return @{ Command = 'usage' } }
            }
            return @{ Command = 'request'; Route = '/screenshot'; Method = 'POST'; Body = $body }
        }
        'move' {
            if ($a.Count -lt 2) { return @{ Command = 'usage' } }
            $body = @{ x = $a[0]; y = $a[1] }
            for ($i = 2; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--space' -and ($i + 1) -lt $a.Count) { $body.space = $a[++$i] }
                else { return @{ Command = 'usage' } }
            }
            return @{ Command = 'request'; Route = '/move'; Method = 'POST'; Body = $body }
        }
        'click' {
            if ($a.Count -lt 2) { return @{ Command = 'usage' } }
            $body = @{ x = $a[0]; y = $a[1] }
            for ($i = 2; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--button' -and ($i + 1) -lt $a.Count) { $body.button = $a[++$i] }
                elseif ($a[$i] -eq '--space' -and ($i + 1) -lt $a.Count) { $body.space = $a[++$i] }
                elseif ($a[$i] -eq '--double') { $body.double = $true }
                else { return @{ Command = 'usage' } }
            }
            return @{ Command = 'request'; Route = '/click'; Method = 'POST'; Body = $body }
        }
        'scroll' {
            if ($a.Count -lt 1) { return @{ Command = 'usage' } }
            $body = @{ dy = $a[0] }
            for ($i = 1; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--x' -and ($i + 1) -lt $a.Count) { $body.x = $a[++$i] }
                elseif ($a[$i] -eq '--y' -and ($i + 1) -lt $a.Count) { $body.y = $a[++$i] }
                else { return @{ Command = 'usage' } }
            }
            return @{ Command = 'request'; Route = '/scroll'; Method = 'POST'; Body = $body }
        }
        'drag' {
            if ($a.Count -lt 4) { return @{ Command = 'usage' } }
            $body = @{ x1 = $a[0]; y1 = $a[1]; x2 = $a[2]; y2 = $a[3] }
            $wait = 400
            for ($i = 4; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--ms' -and ($i + 1) -lt $a.Count) { $body.ms = $a[++$i] }
                else { return @{ Command = 'usage' } }
            }
            if ($body.ms -match '^\d{1,5}$') { $wait = [int]$body.ms }
            return @{ Command = 'request'; Route = '/drag'; Method = 'POST'; Body = $body; TimeoutMs = ($wait + 15000) }
        }
        'ui' {
            $body = @{}
            for ($i = 0; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--hwnd' -and ($i + 1) -lt $a.Count) { $body.hwnd = $a[++$i] }
                elseif ($a[$i] -eq '--name' -and ($i + 1) -lt $a.Count) { $body.name = $a[++$i] }
                elseif ($a[$i] -eq '--depth' -and ($i + 1) -lt $a.Count) { $body.depth = $a[++$i] }
                else { return @{ Command = 'usage' } }
            }
            return @{ Command = 'request'; Route = '/ui'; Method = 'POST'; Body = $body }
        }
        'invoke' {
            $body = @{}
            for ($i = 0; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--hwnd' -and ($i + 1) -lt $a.Count) { $body.hwnd = $a[++$i] }
                elseif ($a[$i] -eq '--name' -and ($i + 1) -lt $a.Count) { $body.name = $a[++$i] }
                else { return @{ Command = 'usage' } }
            }
            if (-not $body.ContainsKey('name')) { return @{ Command = 'usage' } }
            return @{ Command = 'request'; Route = '/invoke'; Method = 'POST'; Body = $body }
        }
        'type' {
            $body = @{}
            $textParts = @()
            for ($i = 0; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--paste') { $body.paste = $true }
                elseif ($a[$i] -eq '--gap' -and ($i + 1) -lt $a.Count) { $body.gapMs = $a[++$i] }
                elseif ($a[$i] -eq '--hwnd' -and ($i + 1) -lt $a.Count) { $body.hwnd = $a[++$i] }
                else { $textParts += $a[$i] }
            }
            if ($textParts.Count -lt 1) { return @{ Command = 'usage' } }
            $body.text = ($textParts -join ' ')
            return @{ Command = 'request'; Route = '/type'; Method = 'POST'; Body = $body; TimeoutMs = 120000 }
        }
        'key' {
            if ($a.Count -lt 1) { return @{ Command = 'usage' } }
            return @{ Command = 'request'; Route = '/key'; Method = 'POST'; Body = @{ combo = ($a -join ' ') } }
        }
        'windows' {
            return @{ Command = 'request'; Route = '/windows'; Method = 'GET'; Body = $null }
        }
        'focus' {
            if ($a.Count -eq 0) { return @{ Command = 'usage' } }
            $idx = [Array]::IndexOf($a, '--hwnd')
            if ($idx -ge 0 -and ($idx + 1) -lt $a.Count) {
                return @{ Command = 'request'; Route = '/focus'; Method = 'POST'; Body = @{ hwnd = $a[$idx + 1] } }
            }
            return @{ Command = 'request'; Route = '/focus'; Method = 'POST'; Body = @{ title = ($a -join ' ') } }
        }
        'foreground' {
            return @{ Command = 'request'; Route = '/foreground'; Method = 'GET'; Body = $null }
        }
        'wait' {
            $body = @{}
            $words = @()
            for ($i = 0; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--title' -and ($i + 1) -lt $a.Count) { $body.title = $a[++$i] }
                elseif ($a[$i] -eq '--timeout' -and ($i + 1) -lt $a.Count) { $body.timeoutMs = $a[++$i] }
                elseif ($a[$i] -eq '--foreground') { $body.foreground = $true }
                elseif ($a[$i] -eq '--gone') { $body.gone = $true }
                elseif ($a[$i] -like '--*') { return @{ Command = 'usage' } }
                else { $words += $a[$i] }
            }
            if (-not $body.ContainsKey('title') -and $words.Count -gt 0) { $body.title = ($words -join ' ') }
            elseif ($words.Count -gt 0) { return @{ Command = 'usage' } }
            if (-not $body.title) { return @{ Command = 'usage' } }
            $wait = 5000
            if ($body.timeoutMs -match '^\d{1,6}$') { $wait = [int]$body.timeoutMs }
            return @{ Command = 'request'; Route = '/wait'; Method = 'POST'; Body = $body; TimeoutMs = ($wait + 15000) }
        }
        'launch' {
            $body = @{}
            $words = @()
            for ($i = 0; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--args' -and ($i + 1) -lt $a.Count) { $body.args = $a[++$i].Trim() }
                elseif ($a[$i] -eq '--wait-title' -and ($i + 1) -lt $a.Count) { $body.waitTitle = $a[++$i] }
                elseif ($a[$i] -eq '--timeout' -and ($i + 1) -lt $a.Count) { $body.timeoutMs = $a[++$i] }
                elseif ($a[$i] -like '--*') { return @{ Command = 'usage' } }
                else { $words += $a[$i] }
            }
            if ($words.Count -eq 0) { return @{ Command = 'usage' } }
            $body.path = ($words -join ' ')
            $wait = 10000
            if ($body.timeoutMs -match '^\d{1,6}$') { $wait = [int]$body.timeoutMs }
            return @{ Command = 'request'; Route = '/launch'; Method = 'POST'; Body = $body; TimeoutMs = ($wait + 15000) }
        }
        'open' {
            $body = @{}
            $words = @()
            for ($i = 0; $i -lt $a.Count; $i++) {
                if ($a[$i] -eq '--args' -and ($i + 1) -lt $a.Count) { $body.args = $a[++$i].Trim() }
                elseif ($a[$i] -in @('--wait', '--wait-title') -and ($i + 1) -lt $a.Count) { $body.waitTitle = $a[++$i] }
                elseif ($a[$i] -eq '--timeout' -and ($i + 1) -lt $a.Count) { $body.timeoutMs = $a[++$i] }
                elseif ($a[$i] -like '--*') { return @{ Command = 'usage' } }
                else { $words += $a[$i] }
            }
            if ($words.Count -eq 0) { return @{ Command = 'usage' } }
            $body.target = ($words -join ' ')
            $wait = 10000
            if ($body.timeoutMs -match '^\d{1,6}$') { $wait = [int]$body.timeoutMs }
            return @{ Command = 'request'; Route = '/open'; Method = 'POST'; Body = $body; TimeoutMs = ($wait + 15000) }
        }
        'selftest' {
            return @{ Command = 'request'; Route = '/selftest'; Method = 'POST'; Body = @{}; TimeoutMs = 130000 }
        }
        'batch' {
            if ($a.Count -eq 0) { return @{ Command = 'usage' } }
            if ($a[0] -eq '--file') {
                if ($a.Count -ne 2) { return @{ Command = 'usage' } }
                return @{ Command = 'request'; Route = '/batch'; Method = 'POST'; Body = $null; RawFile = $a[1]; TimeoutMs = 200000 }
            }
            if ($a[0] -eq '--b64') {
                if ($a.Count -ne 2) { return @{ Command = 'usage' } }
                return @{ Command = 'request'; Route = '/batch'; Method = 'POST'; Body = $null; RawBase64 = $a[1]; TimeoutMs = 200000 }
            }
            return @{ Command = 'request'; Route = '/batch'; Method = 'POST'; Body = $null; RawJson = ($a -join ' '); TimeoutMs = 200000 }
        }
        default { return @{ Command = 'unknown' } }
    }
}
