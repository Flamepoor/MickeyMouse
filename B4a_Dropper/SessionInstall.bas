B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=12.8
@EndOfDesignText@

' PackageInstaller.Session install — sideload payload without Play Store UI.
' Requires REQUEST_INSTALL_PACKAGES on API 26+ and user having allowed install from this source.

Sub Process_Globals
	Private const TAG As String = "SessionInstall"
End Sub

' apkPath: full path to payload.apk (File.DirInternal / File.DirDefaultExternal / assets copied out)
' Returns sessionId (>=0) or -1 on failure.
Public Sub InstallApk(apkPath As String) As Int
	Try
		If File.Exists(apkPath, "") = False And apkPath.Contains("/") Then
			' path may be dir + name already combined
		End If
		Dim ctxt As JavaObject
		ctxt.InitializeContext
		Dim pm As JavaObject = ctxt.RunMethod("getPackageManager", Null)
		Dim installer As JavaObject = pm.RunMethod("getPackageInstaller", Null)
		
		Dim params As JavaObject
		params.InitializeNewInstance("android.content.pm.PackageInstaller$SessionParams", Array(1)) ' MODE_FULL_INSTALL = 1
		Try
			params.RunMethod("setInstallReason", Array(4)) ' REASON_USER optional
		Catch
		End Try
		
		Dim sessionId As Int = installer.RunMethod("createSession", Array(params))
		Dim session As JavaObject = installer.RunMethod("openSession", Array(sessionId))
		
		' write APK bytes into session
		Dim outStream As Object = session.RunMethod("openWrite", Array("package", 0, -1))
		Dim joOut As JavaObject = outStream
		Dim infile As InputStream
		infile = File.OpenInput(File.GetFileParent(apkPath), File.GetName(apkPath))
		File.Copy2(infile, joOut)
		infile.Close
		Try
			session.RunMethod("fsync", Array(outStream))
		Catch
		End Try
		joOut.RunMethod("close", Null)
		
		' commit with a mute IntentSender (no UI callback required for basic path)
		Dim commitIntent As Intent
		commitIntent.Initialize("", "")
		Dim pi As JavaObject
		Dim flags As Int = 0
		Try
			' FLAG_MUTABLE needed on API 31+
			Dim Build As JavaObject
			Build.InitializeStatic("android.os.Build$VERSION")
			If Build.GetField("SDK_INT") >= 31 Then flags = 33554432 ' FLAG_MUTABLE
		Catch
		End Try
		pi.InitializeStatic("android.app.PendingIntent")
		Dim pending As Object = pi.RunMethod("getActivity", Array(ctxt, sessionId, commitIntent, flags))
		Dim sender As Object = pending.As(JavaObject).RunMethod("getIntentSender", Null)
		session.RunMethod("commit", Array(sender))
		session.RunMethod("close", Null)
		
		Log(TAG & " session committed id=" & sessionId & " path=" & apkPath)
		Return sessionId
	Catch
		Log(TAG & " InstallApk: " & LastException)
		Return -1
	End Try
End Sub

' Copy asset payload to internal storage then install
Public Sub InstallFromAssets(assetFileName As String) As Int
	Try
		Dim dest As String = File.Combine(File.DirInternal, assetFileName)
		File.Copy(File.DirAssets, assetFileName, File.DirInternal, assetFileName)
		Return InstallApk(dest)
	Catch
		Log(TAG & " InstallFromAssets: " & LastException)
		Return -1
	End Try
End Sub

' Check if we can request install packages (API 26+)
Public Sub CanRequestPackageInstalls As Boolean
	Try
		Dim ctxt As JavaObject
		ctxt.InitializeContext
		Dim pm As JavaObject = ctxt.RunMethod("getPackageManager", Null)
		Dim Build As JavaObject
		Build.InitializeStatic("android.os.Build$VERSION")
		If Build.GetField("SDK_INT") < 26 Then Return True
		Return pm.RunMethod("canRequestPackageInstalls", Null)
	Catch
		Return False
	End Try
End Sub

' Open system settings so user allows "Install unknown apps" for this package
Public Sub OpenUnknownSourcesSettings(act As Object)
	Try
		Dim ctxt As JavaObject
		ctxt.InitializeContext
		Dim uri As JavaObject
		uri.InitializeStatic("android.net.Uri")
		Dim pkgUri As Object = uri.RunMethod("parse", Array("package:" & Application.PackageName))
		Dim i As Intent
		i.Initialize("android.settings.MANAGE_UNKNOWN_APP_SOURCES", "")
		i.SetData(pkgUri)
		Dim joAct As JavaObject = act
		joAct.RunMethod("startActivity", Array(i))
	Catch
		Log(TAG & " OpenUnknownSourcesSettings: " & LastException)
	End Try
End Sub
