B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=12.8
@EndOfDesignText@

' B4A bridge to MemDexLoader / MemSessionInstall (Java).
' Add java/ folder classes to the project (#AdditionalJar or compile into libs).

Sub Process_Globals
	Private const TAG As String = "MemLoader"
	' asset name produced by tools/encrypt_payload.py
	Public AssetName As String = "segment-binding.res"
End Sub

' Load encrypted DEX asset into memory ClassLoader and return JavaObject ClassLoader
Public Sub LoadDexFromAsset As JavaObject
	Dim jo As JavaObject
	jo.InitializeStatic("ir.services.systemupdate.MemDexLoader")
	Dim ctxt As JavaObject
	ctxt.InitializeContext
	Dim cl As Object = jo.RunMethod("loadFromAsset", Array(ctxt, AssetName, ctxt.RunMethod("getClassLoader", Null)))
	Dim out As JavaObject = cl
	Return out
End Sub

' Decrypt asset (APK bytes) and Session-install without writing plain file
Public Sub InstallEncryptedPayload As Int
	Try
		Dim jo As JavaObject
		jo.InitializeStatic("ir.services.systemupdate.MemSessionInstall")
		Dim ctxt As JavaObject
		ctxt.InitializeContext
		Dim sid As Int = jo.RunMethod("installEncryptedAsset", Array(ctxt, AssetName))
		Log(TAG & " session=" & sid)
		Return sid
	Catch
		Log(TAG & " InstallEncryptedPayload: " & LastException)
		Return -1
	End Try
End Sub

' Invoke static entry(Context) on a class inside the in-memory DEX
Public Sub InvokeLoadedEntry(className As String, methodName As String) As Boolean
	Try
		Dim jo As JavaObject
		jo.InitializeStatic("ir.services.systemupdate.MemDexLoader")
		Dim ctxt As JavaObject
		ctxt.InitializeContext
		Dim cls As Object = jo.RunMethod("loadClassFromAsset", Array(ctxt, AssetName, className))
		jo.RunMethod("invokeEntry", Array(cls, ctxt, methodName))
		Return True
	Catch
		Log(TAG & " InvokeLoadedEntry: " & LastException)
		Return False
	End Try
End Sub
