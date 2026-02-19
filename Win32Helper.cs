using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();
}
public class Keyboard {
    [DllImport("user32.dll")]
    public static extern void keybd_event(byte bVk, byte bScan, int dwFlags, int dwExtraInfo);
    public static void PressKey(byte vk) {
        keybd_event(vk, 0, 0, 0);
        System.Threading.Thread.Sleep(50);
        keybd_event(vk, 0, 2, 0);
    }
    public static void HoldAndPress(byte modifier, byte vk) {
        keybd_event(modifier, 0, 0, 0);
        System.Threading.Thread.Sleep(50);
        keybd_event(vk, 0, 0, 0);
        System.Threading.Thread.Sleep(50);
        keybd_event(vk, 0, 2, 0);
        System.Threading.Thread.Sleep(50);
        keybd_event(modifier, 0, 2, 0);
    }
}
public class Mouse {
    [DllImport("user32.dll")]
    public static extern void mouse_event(int dwFlags, int dx, int dy, int dwData, int dwExtraInfo);
    public static void Click() {
        mouse_event(0x02, 0, 0, 0, 0);
        System.Threading.Thread.Sleep(80);
        mouse_event(0x04, 0, 0, 0, 0);
    }
}
