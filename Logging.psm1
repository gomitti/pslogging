
<#
 # 汎用ログ処理
#>

<#
.SYNOPSIS
ログレベルの優先順位を定義するグローバルハッシュテーブル。

.DESCRIPTION
この `$Global:LogLevelPriority` は、各ログレベル（DEBUG, INFO, WARN, ERROR）に数値を割り当てて優先順位を管理するためのハッシュテーブルです。
主にログ出力のフィルタリングに使用され、現在のログレベルよりも低い優先度のログは出力されないよう制御できます。

.KEYS
- DEBUG: 1（最も詳細なログ）
- INFO: 2（通常の情報ログ）
- WARN: 4（警告レベルのログ）
- ERROR: 8（エラーや障害レベルのログ）

.NOTES
- 数値はビットフラグとしても扱えるよう設計されています。
- 他の関数（例：Write-Log）でログレベルの比較に使用されます。
- `$Global:` スコープに定義することで、モジュール全体からアクセス可能になります。
#>
$Global:LogLevelPriority = @{
    DEBUG = 1
    INFO  = 2
    WARN  = 4
    ERROR = 8
}

[int]$script:DefaultLogLevel = $Global:LogLevelPriority["INFO"]

$script:DefaultLogPath = "$PSScriptRoot\log.log"
<#
.SYNOPSIS
指定されたログファイルパスが書き込み可能かどうかを検証する関数。

.DESCRIPTION
Test-LogPath 関数は、指定されたパスが空でないか、既存のファイルか、書き込み可能なファイルとして扱えるかを確認します。
フォルダパスや無効なパスは除外され、ファイルが存在しない場合でも書き込み可能かどうかをテストします。

.PARAMETER path
検証対象のファイルパス。空文字列やフォルダパスは無効と判定されます。

.RETURNS
[bool] 書き込み可能なファイルパスであれば $true、それ以外は $false。

.EXAMPLE
Test-LogPath -path "C:\Logs\app.log"

.EXAMPLE
if (Test-LogPath $path) {
    Write-Log -level INFO -Msg "ログ出力成功" -path $path
}

.NOTES
- ファイルが存在しない場合でも、Add-Content による書き込みテストで作成可能かを確認します。
- フォルダパス（Container）はログファイルとして不適切なため、$false を返します。
#>
function Test-LogPath($path){
    if ([string]::IsNullOrEmpty($path)){
        return $false
    }
    if(Test-Path -PathType Leaf -Path $path){
        return $true
    }
    if(Test-Path -PathType Container -Path $path){
        return $false
    }


    [bool]$res = $false
    try{
        New-Item -Path $path -Value "" -Force | Out-Null    
        $res=$true
    }catch{
        $res=$false
    }
    return $res
}

<#
.SYNOPSIS
指定されたログレベルとメッセージを、指定されたファイルに書き出す関数。

.DESCRIPTION
Write-Log 関数は、ログレベル、メッセージ、保存先パス、およびエンコーディングを指定してログをファイルに出力します。
ログにはタイムスタンプが自動的に付加され、ログレベルに応じたラベルが付けられます。
保存先パスが無効な場合は例外をスローします。

.PARAMETER level
ログレベルを指定します。LogLevelPriority 型で、DEBUG, INFO, WARN, ERROR のいずれかを指定可能です。

.PARAMETER Msg
ログとして出力するメッセージ文字列。

.PARAMETER path
ログファイルの保存先パス。ファイルが存在しない場合は自動作成されますが、パスが無効な場合は例外が発生します。

.PARAMETER Encoding
ファイル出力時の文字エンコーディング。省略時は "utf8"。使用可能な値は utf8, utf8BOM, utf7, utf32, ascii, bigendianunicode, unicode, default, oem。

.EXAMPLE
Write-Log -level INFO -Msg "アプリケーション開始" -path "C:\Logs\app.log"

.EXAMPLE
Write-Log -level ERROR -Msg "致命的なエラーが発生しました" -path "C:\Logs\error.log" -Encoding "utf8BOM"

.NOTES
- ログファイルのパスは事前に Test-LogPath 関数で検証されます。
- ログ出力には Add-Content を使用しています。
#>
function Write-Log{
 Param(
    [Parameter(Mandatory)]
    [string]$level,
    [Parameter(Mandatory)]
    [string]$Msg,
    [Parameter(Mandatory)]
    [string]$path,
    [Parameter()]
    [ValidateSet("utf8","utf8BOM", "utf7", "utf32", "ascii", "bigendianunicode", "unicode", "default", "oem")]
    [string]$Encoding="utf8")

    if(-not (Test-LogPath -path $path)){
        throw "ログファイル書き出しに失敗しました"
    }    

    $timestamp = Get-Date -Format "yyyy/MM/dd HH:mm:ss.fff"
   
    # 現在のログレベルよりも優先度が低い場合は出力しない
    if ($Global:LogLevelPriority[$level] -lt $script:DefaultLogLevel) {
        return
    }

    $lv=""
    switch ($level)
    {
        DEBUG {$lv = "DEBUG"}
        INFO {$lv = "INFO"}
        WARN {$lv = "WARN"}
        ERROR {$lv = "ERROR"}
        Default {$lv="INFO"}
    }

    [void](Add-Content -Value "$timestamp [$level]:$Msg" -Path $path -Encoding $Encoding)
}

function Log-StartFunction ()
{
    $callerFunc = Get-PSCallStack | Select-Object -Skip 1 -First 1 | ForEach-Object { $_.FunctionName }
    $scriptName = $MyInvocation.ScriptName
    $msg = "Start {Function=$callerFunc, Name=$scriptName}"   
    Write-Log -level "INFO" -Msg $msg -path $script:DefaultLogPath -Encoding "utf8"
}

function Log-EndFunction ()
{
    $callerFunc = Get-PSCallStack | Select-Object -Skip 1 -First 1 | ForEach-Object { $_.FunctionName }
    $scriptName = $MyInvocation.ScriptName
    $msg = "End   {Function=$callerFunc, Name=$scriptName}"   
    Write-Log -level "INFO" -Msg $msg -path $script:DefaultLogPath -Encoding "utf8"
}

function Set-DefaultLogPath{
    Param([string]$Path)
    $script:DefaultLogPath =$Path
}

function Set-DefaultLogLevel{
    Param([string]$Level)
    $script:DefaultLogLevel=$Global:LogLevelPriority[$Level]
}
Export-ModuleMember -Function Test-LogPath
Export-ModuleMember -Function Log-StartFunction
Export-ModuleMember -Function Log-EndFunction
Export-ModuleMember -Function Set-DefaultLogPath
Export-ModuleMember -Function Set-DefaultLogLevel
