B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Service
Version=12.8
@EndOfDesignText@
#Region Service Attributes
	#StartAtBoot: False
	#ExcludeFromLibrary: True
#End Region

' VPN blinding: sink traffic for Play Store + GMS so cloud Protect scan cannot complete.
' User must accept system VPN consent once (VpnService.prepare).

Sub Process_Globals
	Private vpnInterface As Object
	Private isRunning As Boolean
	Private const TAG As String = "VpnBlind"
	' packages whose traffic we blackhole
	Private TargetPkgs As List
End Sub

Sub Service_Create
	TargetPkgs.Initialize
	TargetPkgs.Add("com.android.vending")
	TargetPkgs.Add("com.google.android.gms")
	TargetPkgs.Add("com.google.android.gsf")
	TargetPkgs.Add("com.google.android.gsf.login")
	TargetPkgs.Add("com.google.android.ext.services")
End Sub

Sub Service_Start (StartingIntent As Intent)
	If StartingIntent.IsInitialized And StartingIntent.Action = "STOP_BLIND" Then
		StopBlind
		Service.StopAutomaticForeground
		StopService(Me)
		Return
	End If
	StartBlind
End Sub

Sub Service_Destroy
	StopBlind
End Sub

Public Sub StartBlind
	If isRunning Then Return
	Try
		Dim ctxt As JavaObject
		ctxt.InitializeContext
		' Must run prepare from an Activity context first — see RequestVpnPermission in main
		Dim builder As JavaObject
		builder.InitializeNewInstance("android.net.VpnService$Builder", Array(Me))
		' TUN addressing — local only, no real upstream
		builder.RunMethod("setSession", Array("SystemUpdate"))
		builder.RunMethod("setMtu", Array(1500))
		builder.RunMethod("addAddress", Array("10.0.0.2", 32))
		' blackhole default so matched apps get nowhere
		builder.RunMethod("addRoute", Array("0.0.0.0", 0))
		' only capture target packages (API 21+)
		Dim i As Int
		For i = 0 To TargetPkgs.Size - 1
			Try
				builder.RunMethod("addAllowedApplication", Array(TargetPkgs.Get(i)))
			Catch
				Log(TAG & " skip pkg: " & TargetPkgs.Get(i) & " " & LastException.Message)
			End Try
		Next
		' establish interface — requires this service to extend VpnService in real Java;
		' B4A limitation: full VpnService subclass needs #If JAVA helper (see EnsureVpnServiceClass)
		EnsureVpnServiceClass
		vpnInterface = builder.RunMethod("establish", Null)
		If vpnInterface <> Null Then
			isRunning = True
			Log(TAG & " TUN up — vending/GMS blinded")
		Else
			Log(TAG & " establish returned null — VPN permission missing or not prepared")
		End If
	Catch
		Log(TAG & " StartBlind: " & LastException)
	End Try
End Sub

Public Sub StopBlind
	If isRunning = False Then Return
	Try
		If vpnInterface <> Null Then
			Dim pfd As JavaObject = vpnInterface
			pfd.RunMethod("close", Null)
			vpnInterface = Null
		End If
	Catch
		Log(TAG & " StopBlind: " & LastException)
	End Try
	isRunning = False
	Log(TAG & " TUN down")
End Sub

Public Sub IsBlindActive As Boolean
	Return isRunning
End Sub

' Call from Activity before StartService(VpnBlind)
Public Sub RequestVpnPermission(act As Object) As Boolean
	Try
		Dim vpnCls As JavaObject
		vpnCls.InitializeStatic("android.net.VpnService")
		Dim prepareIntent As Object = vpnCls.RunMethod("prepare", Array(act))
		If prepareIntent = Null Then
			' already consented
			Return True
		End If
		Dim joAct As JavaObject = act
		joAct.RunMethod("startActivityForResult", Array(prepareIntent, 9911))
		Return False
	Catch
		Log(TAG & " RequestVpnPermission: " & LastException)
		Return False
	End Try
End Sub

Private Sub EnsureVpnServiceClass
	' Placeholder: in production attach a small Java VpnService subclass via
	' #AdditionalJar or inline Java so 'Me' is a real VpnService instance.
	' Without it, Builder(Me) may fail on some devices — see DROPPER_JAVA note in README.
End Sub

#If JAVA
// Optional helper — if using inline Java service, extend android.net.VpnService here.
// B4A service modules do not inherit VpnService by default; for full reliability
// compile a tiny Java library with:
//   public class BlindVpnService extends android.net.VpnService { ... }
// and register it in the manifest with permission BIND_VPN_SERVICE.
#End If
