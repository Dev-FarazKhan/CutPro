[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OutputDirectory,
    [ValidateSet('Driver','Analysis','Tests','Android')][string]$Stage='Driver',
    [string]$FlutterRoot='E:\flutter',
    [string]$AndroidUserHome='E:\CutPro_Work_20261207_171204_150\android-user'
)

$ErrorActionPreference='Stop'
$project=Split-Path -Parent $PSScriptRoot
$minimumSystemBytes=5GB
function Assert-SystemStorage {
    if ((Get-PSDrive C).Free -lt $minimumSystemBytes) {
        throw 'CutPro verification stopped because C: has less than 5 GiB free.'
    }
}
Assert-SystemStorage
if ($Stage -eq 'Driver') {
    $absolute=[IO.Path]::GetFullPath($OutputDirectory)
    if ([IO.Path]::GetPathRoot($absolute) -ne 'E:\') {
        throw 'Use a local E: directory for logs and temporary files.'
    }
    $null=New-Item -ItemType Directory -Path $absolute -Force
    $limits=@{Analysis=8; Tests=18; Android=30}
    foreach ($step in @('Analysis','Tests','Android')) {
        Assert-SystemStorage
        $stdout=Join-Path $absolute ($step.ToLowerInvariant()+'.log')
        $stderr=Join-Path $absolute ($step.ToLowerInvariant()+'.err.log')
        $options=[Diagnostics.ProcessStartInfo]::new()
        $options.FileName=(Get-Process -Id $PID).Path
        $options.WorkingDirectory=$project
        $options.UseShellExecute=$false
        $options.CreateNoWindow=$true
        $options.RedirectStandardOutput=$true
        $options.RedirectStandardError=$true
        foreach ($arg in @('-NoProfile','-File',$PSCommandPath,'-Stage',$step,
            '-OutputDirectory',$absolute,'-FlutterRoot',$FlutterRoot,'-AndroidUserHome',$AndroidUserHome)) {
            $options.ArgumentList.Add($arg)
        }
        $child=[Diagnostics.Process]::Start($options)
        $output=[IO.File]::Create($stdout)
        $errors=[IO.File]::Create($stderr)
        try {
            $outTask=$child.StandardOutput.BaseStream.CopyToAsync($output)
            $errorTask=$child.StandardError.BaseStream.CopyToAsync($errors)
            $deadline=[DateTime]::UtcNow.AddMinutes($limits[$step])
            while (!$child.WaitForExit(800)) {
                Assert-SystemStorage
                if ([DateTime]::UtcNow -ge $deadline) {
                    throw "$step exceeded its wall-clock deadline."
                }
            }
            if ($child.ExitCode -ne 0) {
                throw "$step exited with code $($child.ExitCode). Read its E-drive logs."
            }
        } finally {
            if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
            if ($null -ne $outTask) { $outTask.GetAwaiter().GetResult() }
            if ($null -ne $errorTask) { $errorTask.GetAwaiter().GetResult() }
            $output.Dispose()
            $errors.Dispose()
            $child.Dispose()
        }
        "$step passed"
    }
    exit 0
}
$tempPath=Join-Path $OutputDirectory 'temp'
$null=New-Item -ItemType Directory -Path $tempPath -Force
$env:TEMP=$tempPath
$env:TMP=$tempPath
$env:PUB_CACHE='E:\PubCache'
$env:GRADLE_USER_HOME='E:\Gradle'
$env:ANDROID_HOME='E:\AndroidSDK'
$env:ANDROID_USER_HOME=$AndroidUserHome
$env:JAVA_HOME='C:\Program Files\Android\Android Studio\jbr'
$env:JAVA_TOOL_OPTIONS="-Duser.home=$AndroidUserHome -Djava.io.tmpdir=$tempPath"
$env:CI='true'
$env:FLUTTER_SUPPRESS_ANALYTICS='true'
$flutter=Join-Path $FlutterRoot 'bin\flutter.bat'
Set-Location -LiteralPath $project
switch ($Stage) {
    'Analysis' { & $flutter analyze --no-pub }
    'Tests' {
        $env:CUTPRO_TEST_FFMPEG=(Get-Command ffmpeg.exe).Source
        & $flutter test --no-pub --reporter expanded
    }
    'Android' {
        Set-Location -LiteralPath (Join-Path $project 'android')
        $started=Get-Date
        & .\gradlew.bat --offline --no-daemon --console=plain :app:assembleDebug :app:testDebugUnitTest
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        $apk=Get-Item -LiteralPath (Join-Path $project 'build\app\outputs\apk\debug\app-debug.apk')
        if ($apk.LastWriteTime -lt $started.AddSeconds(-2) -or $apk.Length -le 0) {
            throw 'Fresh APK was not found'
        }
        $signer=Get-ChildItem -Directory -LiteralPath 'E:\AndroidSDK\build-tools' | Sort-Object Name -Descending |
          ForEach-Object { Join-Path $_.FullName 'apksigner.bat' } | Where-Object { Test-Path -LiteralPath $_ } |
          Select-Object -First 1
        if (!$signer) { throw 'Android APK signature verifier was not found' }
        & $signer verify $apk.FullName
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        'APK signature verified'
    }
}
exit $LASTEXITCODE
