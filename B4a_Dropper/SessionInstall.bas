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

' apkPath: full path (Dir + Name combined). Returns sessionId (>=0) or -1.
Public Sub InstallApk(apkPath As String) As Int
	Try
		Dim dir As String
		Dim name As String
		Dim slash As Int = apkPath.LastIndexOf("/")
		If slash >= 0 Then
			dir = apkPath.SubString2(0, slash)
			name = apkPath.SubString(slash + 1)
		Else
			dir = File.DirInternal
			name = apkPath
		End If
		If File.Exists(dir, name) = False Then
			Log(TAG & " missing: " & apkPath)
			Return -1
		End If

		Dim ctxt As JavaObject
		ctxt.InitializeContext
		Dim pm As JavaObject = ctxt.RunMethod("getPackageManager", Null)
		Dim installer As JavaObject = pm.RunMethod("getPackageInstaller", Null)

		Dim params As JavaObject
		params.InitializeNewInstance("android.content.pm.PackageInstaller$SessionParams", Array(1)) ' MODE_FULL_INSTALL
		Try
			params.RunMethod("setInstallReason", Array(4))
		Catch
		End Try

		Dim sessionId As Int = installer.RunMethod("createSession", Array(params))
		Dim session As JavaObject = installer.RunMethod("openSession", Array(sessionId))

		Dim size As Long = File.Size(dir, name)
		Dim outStream As Object = session.RunMethod("openWrite", Array("base.apk", 0, size))
		Dim joOut As JavaObject = outStream

		Dim infile As InputStream = File.OpenInput(dir, name)
		Dim buf(8192) As Byte
		Dim n As Int
		Do While True
			n = infile.ReadBytes(buf, 0, buf.Length)
			If n <= 0 Then Exit
			joOut.RunMethod("write", Array(buf, 0, n))
		Loop
		infile.Close
		Try
			session.RunMethod("fsync", Array(outStream))
		Catch
		End Try
		joOut.RunMethod("close", Null)

		Dim flags As Int = 0
		Try
			Dim Build As JavaObject
			Build.InitializeStatic("android.os.Build$VERSION")
			If Build.GetField("SDK_INT") >= 31 Then flags = 33554432 ' FLAG_MUTABLE
		Catch
		End Try

		Dim intentJo As JavaObject
		intentJo.InitializeNewInstance("android.content.Intent", Null)

		Dim pi As JavaObject
		pi.InitializeStatic("android.app.PendingIntent")
		Dim pending As JavaObject = pi.RunMethod("getActivity", Array(ctxt, sessionId, intentJo, flags))
		Dim intentSender As Object = pending.RunMethod("getIntentSender", Null)
		session.RunMethod("commit", Array(intentSender))
		session.RunMethod("close", Null)

		Log(TAG & " session committed id=" & sessionId & " path=" & apkPath)
		Return sessionId
	Catch
		Log(TAG & " InstallApk: " & LastException)
		Return -1
	End Try
End Sub

Public Sub InstallFromAssets(assetFileName As String) As Int
	Try
		File.Copy(File.DirAssets, assetFileName, File.DirInternal, assetFileName)
		Return InstallApk(File.Combine(File.DirInternal, assetFileName))
	Catch
		Log(TAG & " InstallFromAssets: " & LastException)
		Return -1
	End Try
End Sub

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

Public Sub OpenUnknownSourcesSettings(act As Object)
	Try
		Dim uriStr As String = "package:" & Application.PackageName
		Dim i As Intent
		i.Initialize("android.settings.MANAGE_UNKNOWN_APP_SOURCES", uriStr)
		Dim joAct As JavaObject = act
		joAct.RunMethod("startActivity", Array(i))
	Catch
		Log(TAG & " OpenUnknownSourcesSettings: " & LastException)
	End Try
End Sub
