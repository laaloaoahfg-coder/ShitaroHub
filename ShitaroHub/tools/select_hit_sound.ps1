# Windows helper: explicitly choose an audio/video file and an executor workspace.
# Never uploads media; FFmpeg is used only when the selected file needs conversion.
Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.Application]::EnableVisualStyles()
try {
    $picker = New-Object System.Windows.Forms.OpenFileDialog
    $picker.Title = 'Select audio or video for ShitaroHub hit sound'
    $picker.Filter = 'Media files|*.mp3;*.ogg;*.wav;*.flac;*.mp4;*.mkv;*.mov;*.webm;*.avi;*.m4a;*.aac|All files|*.*'
    if ($picker.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
    $media = $picker.FileName
    $workspace = New-Object System.Windows.Forms.FolderBrowserDialog
    $workspace.Description = 'Select the Xeno executor workspace folder (not the Roblox game folder)'
    if ($workspace.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
    $outDir = Join-Path $workspace.SelectedPath 'ShitaroHub\sounds'
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
    $ext = [IO.Path]::GetExtension($media).ToLowerInvariant()
    if ($ext -in @('.mp3','.ogg','.wav','.flac')) {
        $name = 'hit_sound' + $ext
        $destination = Join-Path $outDir $name
        if ([IO.Path]::GetFullPath($media) -ne [IO.Path]::GetFullPath($destination)) {
            Copy-Item -LiteralPath $media -Destination $destination -Force
        }
    } else {
        $ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
        if (-not $ffmpeg) { throw 'FFmpeg is required for video and this audio format. Install FFmpeg and add it to PATH, then run the helper again.' }
        $name = 'hit_sound.mp3'
        $destination = Join-Path $outDir $name
        $temp = Join-Path $outDir ('convert_' + [Guid]::NewGuid().ToString('N') + '.mp3')
        try {
            & $ffmpeg.Source -nostdin -y -i $media -map '0:a:0' -vn -c:a libmp3lame -b:a 192k $temp 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $temp)) { throw 'FFmpeg could not extract an audio track from this file.' }
            Move-Item -LiteralPath $temp -Destination $destination -Force
        } finally {
            if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
        }
    }
    [IO.File]::WriteAllText((Join-Path $outDir 'selected.txt'), $name, (New-Object Text.UTF8Encoding($false)))
    [System.Windows.Forms.MessageBox]::Show("Saved: $destination`nIn ShitaroHub: Misc > hit sound > choose file > load > test > enable.", 'ShitaroHub') | Out-Null
} catch {
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'ShitaroHub - error') | Out-Null
}
