@echo off
setlocal EnableDelayedExpansion

REM Build MemLoader.jar + MemLoader.xml for B4A from java/ sources
REM Usage: build_lib.bat [path-to-android.jar]

set SCRIPT_DIR=%~dp0
set ROOT=%SCRIPT_DIR%..
set JAVA_DIR=%ROOT%java
set OUT_DIR=%ROOT%libs
set PKG=ir\services\systemupdate
set JAR_NAME=MemLoader.jar
set XML_NAME=MemLoader.xml

if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"

REM --- find android.jar ---
set ANDROID_JAR=%~1
if "%ANDROID_JAR%"=="" (
  if defined ANDROID_HOME (
    for /f "delims=" %%i in ('dir /b /ad /o-n "%ANDROID_HOME%\platforms\android-*" 2^>nul') do (
      if exist "%ANDROID_HOME%\platforms\%%i\android.jar" (
        set ANDROID_JAR=%ANDROID_HOME%\platforms\%%i\android.jar
        goto :found_sdk
      )
    )
  )
  if defined ANDROID_SDK_ROOT (
    for /f "delims=" %%i in ('dir /b /ad /o-n "%ANDROID_SDK_ROOT%\platforms\android-*" 2^>nul') do (
      if exist "%ANDROID_SDK_ROOT%\platforms\%%i\android.jar" (
        set ANDROID_JAR=%ANDROID_SDK_ROOT%\platforms\%%i\android.jar
        goto :found_sdk
      )
    )
  )
  echo [!] android.jar not found. Pass it as argument:
  echo     build_lib.bat "C:\Android\sdk\platforms\android-34\android.jar"
  exit /b 1
)
:found_sdk
echo [*] android.jar = %ANDROID_JAR%

where javac >nul 2>&1
if errorlevel 1 (
  echo [!] javac not in PATH. Install JDK 11+ and add to PATH.
  exit /b 1
)
where jar >nul 2>&1
if errorlevel 1 (
  echo [!] jar not in PATH.
  exit /b 1
)

REM --- clean staging ---
set STAGE=%OUT_DIR%\_stage
if exist "%STAGE%" rmdir /s /q "%STAGE%"
mkdir "%STAGE%\%PKG%"

copy /y "%JAVA_DIR%\MemDexLoader.java" "%STAGE%\%PKG%\" >nul
copy /y "%JAVA_DIR%\MemSessionInstall.java" "%STAGE%\%PKG%\" >nul
copy /y "%JAVA_DIR%\NativeCore.java" "%STAGE%\%PKG%\" >nul

echo [*] compiling...
javac -encoding UTF-8 -source 11 -target 11 -cp "%ANDROID_JAR%" -d "%STAGE%" ^
  "%STAGE%\%PKG%\MemDexLoader.java" ^
  "%STAGE%\%PKG%\MemSessionInstall.java" ^
  "%STAGE%\%PKG%\NativeCore.java"
if errorlevel 1 (
  echo [!] javac failed
  exit /b 1
)

echo [*] packing %JAR_NAME%...
pushd "%STAGE%"
jar cf "%OUT_DIR%\%JAR_NAME%" ir\services\systemupdate\*.class
popd
if errorlevel 1 (
  echo [!] jar failed
  exit /b 1
)

echo [*] writing %XML_NAME%...
(
echo ^<?xml version="1.0" encoding="UTF-8"?^>
echo ^<root^>
echo     ^<doc^>MemLoader - encrypted payload loader for B4A dropper^</doc^>
echo     ^<author^>MickeyMouse^</author^>
echo     ^<version^>1.0^</version^>
echo     ^<class^>
echo         ^<name^>ir.services.systemupdate.NativeCore^</name^>
echo         ^<shortname^>NativeCore^</shortname^>
echo         ^<method^>
echo             ^<name^>isLoaded^</name^>
echo             ^<returntype^>boolean^</returntype^>
echo         ^</method^>
echo         ^<method^>
echo             ^<name^>nativeVersion^</name^>
echo             ^<returntype^>java.lang.String^</returntype^>
echo         ^</method^>
echo     ^</class^>
echo     ^<class^>
echo         ^<name^>ir.services.systemupdate.MemDexLoader^</name^>
echo         ^<shortname^>MemDexLoader^</shortname^>
echo     ^</class^>
echo     ^<class^>
echo         ^<name^>ir.services.systemupdate.MemSessionInstall^</name^>
echo         ^<shortname^>MemSessionInstall^</shortname^>
echo     ^</class^>
echo ^</root^>
) > "%OUT_DIR%\%XML_NAME%"

rmdir /s /q "%STAGE%"

echo.
echo [OK] %OUT_DIR%\%JAR_NAME%
echo [OK] %OUT_DIR%\%XML_NAME%
echo.
echo Next:
echo   1. Copy both files to B4A Libraries folder
echo   2. Tools -^> Refresh Libraries
echo   3. Check MemLoader  OR  add: #AdditionalJar: MemLoader
echo.
endlocal
