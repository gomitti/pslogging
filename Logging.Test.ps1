# Logger.Tests.ps1
Import-Module Pester
Import-Module "$PSScriptRoot\Logging.psm1" -Force

Describe "Logger Module Tests" {

    BeforeAll{
        $testLogPath = "$PSScriptRoot\test.log"
        Set-DefaultLogPath -Path $testLogPath
    }
    Context "Test-LogPath" {
        It "should return true for writable file path" {
            $result = Test-LogPath -path $testLogPath
            $result | Should Be $True
        }

        It "should return false for empty path" {
            Test-LogPath -path "" | Should Be $False
        }

        It "should return false for folder path" {
            Test-LogPath -path $PSScriptRoot | Should Be $False
        }
    }

    Context "Log-StartFunction" {
        function StartDummyFunction {
            Log-StartFunction
        }

        It "should log start and end of DummyFunction" {
            Set-DefaultLogLevel -Level "INFO"
            Remove-Item $testLogPath -ErrorAction SilentlyContinue
            StartDummyFunction
            $content = Get-Content $testLogPath
            $content | Should Match "Start"
        }
    }

    AfterAll {
       Remove-Item $testLogPath -ErrorAction SilentlyContinue
    }
}