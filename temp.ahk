
#Requires AutoHotkey v2.0
#SingleInstance Force

SendMode("Event")
CoordMode("Mouse", "Window")
SetKeyDelay(10, 10)
InstallKeybdHook()

; バーコード受信用のInputHook
scanHook := InputHook("T5", "{Esc}")
scanHook.VisibleText := false
scanHook.VisibleNonText := false
scanHook.KeyOpt("{vk42}", "+ES")

#HotIf WinActive("ahk_exe YD04010.exe")

; プレフィックス
Insert::CollectBarcode()
$^n::CollectBarcode()

#HotIf

; =====================================
; バーコード受信・一時保存・TCAS操作
; =====================================
CollectBarcode()
{
    global scanHook
    static busy := false

    if busy
        return

    busy := true

    try
    {
        ; バーコードデータの受信開始
        scanHook.Start()

        ; サフィックスの受信を待つ
        scanHook.Wait()

        ; Ctrl+B以外で終了した場合は中止
        if (scanHook.EndReason != "EndKey"
            || StrLower(scanHook.EndKey) != "b"
            || !InStr(scanHook.EndMods, "^"))
        {
            MsgBox("バーコードの受信に失敗しました。")
            return
        }

        ; バーコードデータを変数に一時保存
        barcode := scanHook.Input

        ; 12桁の数字であることを確認
        if !RegExMatch(barcode, "^[0-9]{12}$")
        {
            MsgBox("バーコードデータが不正です。`n"
                . "受信データ：" . barcode)
            return
        }

        ; TCASの画面操作開始
        CheckTCAS()

        ControlClick(
            "WindowsForms10.BUTTON.app.0.378734a28", "A")

        CheckTCAS()

        ControlClick(
            "WindowsForms10.BUTTON.app.0.378734a16", "A")

        ; 画面切り替え待ち
        Sleep(500)

        ; バーコード入力欄にフォーカスを移動
        CheckTCAS()

        target := ControlGetHwnd(
            "WindowsForms10.Window.8.app.0.378734a18", "A")

        ControlFocus(target)
        Sleep(100)

        ; フォーカス移動を確認
        CheckTCAS()

        if (ControlGetFocus("A") != target)
            throw Error("入力欄にフォーカスを移動できません。")

        ; 一時保存したバーコードデータを入力
        Send(barcode)

        Sleep(300)

        ; 検索ボタンをクリック
        CheckTCAS()

        ControlClick(
            "WindowsForms10.BUTTON.app.0.378734a30", "A")

        Sleep(300)

        ; 検索結果をダブルクリック
        CheckTCAS()
        Click(125, 255, 2)
    }
    catch Error as err
    {
        MsgBox("TCASの自動操作に失敗しました。`n"
            . err.Message)
    }
    finally
    {
        if scanHook.InProgress
            scanHook.Stop()

        busy := false
    }
}

; TCASがアクティブか確認
CheckTCAS()
{
    if !WinActive("ahk_exe YD04010.exe")
        throw Error("TCASがアクティブではありません。")
}
