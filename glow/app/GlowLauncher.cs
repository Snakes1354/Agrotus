// Glow.exe: starts Glow.ps1 (next to this file) in Windows PowerShell without
// a console window. Any arguments are passed on, so "Glow.exe -Undo" works
// like "Glow.ps1 -Undo". With arguments it waits and returns Glow's exit code.
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

[assembly: AssemblyTitle("Glow")]
[assembly: AssemblyProduct("Glow")]
[assembly: AssemblyDescription("Make Windows look better")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

static class GlowLauncher {
    [DllImport("kernel32.dll")]
    static extern bool AttachConsole(int processId);

    // Quotes one argument the way Windows programs read them back.
    static string Quote(string arg) {
        if (arg.Length > 0 && arg.IndexOfAny(new char[] { ' ', '\t', '"' }) < 0) { return arg; }
        StringBuilder sb = new StringBuilder("\"");
        int slashes = 0;
        foreach (char c in arg) {
            if (c == '\\') { slashes++; continue; }
            if (c == '"') { sb.Append('\\', slashes * 2 + 1); }
            else { sb.Append('\\', slashes); }
            slashes = 0;
            sb.Append(c);
        }
        sb.Append('\\', slashes * 2);
        sb.Append('"');
        return sb.ToString();
    }

    [STAThread]
    static int Main(string[] args) {
        string dir = AppDomain.CurrentDomain.BaseDirectory;
        string script = Path.Combine(dir, "Glow.ps1");
        if (!File.Exists(script)) {
            MessageBox.Show("Glow.ps1 is missing from " + dir + ". Reinstall Glow to fix this.", "Glow",
                MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 2;
        }
        string system = Environment.GetFolderPath(Environment.SpecialFolder.System);
        string powershell = Path.Combine(system, @"WindowsPowerShell\v1.0\powershell.exe");
        if (!File.Exists(powershell)) { powershell = "powershell.exe"; }

        StringBuilder line = new StringBuilder("-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ");
        line.Append(Quote(script));
        foreach (string a in args) { line.Append(' ').Append(Quote(a)); }

        // Started from a terminal: show Glow's messages there.
        bool console = args.Length > 0 && AttachConsole(-1);

        ProcessStartInfo info = new ProcessStartInfo(powershell, line.ToString());
        info.UseShellExecute = false;
        info.CreateNoWindow = !console;
        info.WorkingDirectory = dir;
        try {
            using (Process p = Process.Start(info)) {
                if (args.Length == 0) { return 0; }
                p.WaitForExit();
                return p.ExitCode;
            }
        }
        catch (Exception e) {
            MessageBox.Show("Glow couldn't start Windows PowerShell:\n\n" + e.Message, "Glow",
                MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
