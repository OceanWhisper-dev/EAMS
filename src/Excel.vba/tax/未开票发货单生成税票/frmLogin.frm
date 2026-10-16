VERSION 5.00
Begin {C62A69F0-16DC-11CE-9E98-00AA00574A4F} frmLogin 
   Caption         =   "EAMS2026 登录"
   ClientHeight    =   3036
   ClientLeft      =   108
   ClientTop       =   456
   ClientWidth     =   4320
   OleObjectBlob   =   "frmLogin.frx":0000
   StartUpPosition =   1  '所有者中心
End
Attribute VB_Name = "frmLogin"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False

    Option Explicit

    ' 登录按钮
    Private Sub btnLogin_Click()
        If modLogin.DoLogin(Trim(txtUser.Text), txtPass.Text, chkRemember.value) Then
            Me.Tag = "OK"
            Me.Hide
        End If
    End Sub

    ' 取消按钮
    Private Sub btnCancel_Click()
        Me.Tag = ""
        Me.Hide
    End Sub

    ' 回车键：用户名/密码框内按 Enter 触发登录
    Private Sub txtUser_KeyDown(ByVal KeyCode As MSForms.ReturnInteger, ByVal Shift As Integer)
        If KeyCode = 13 Then btnLogin_Click
    End Sub

    Private Sub txtPass_KeyDown(ByVal KeyCode As MSForms.ReturnInteger, ByVal Shift As Integer)
        If KeyCode = 13 Then btnLogin_Click
    End Sub

    ' ESC/关闭按钮 = 取消
    Private Sub UserForm_QueryClose(Cancel As Integer, CloseMode As Integer)
        If CloseMode = 0 Then Me.Tag = ""
    End Sub

