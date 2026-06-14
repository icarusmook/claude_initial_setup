using System;
using System.IO;

// Generic mock stub: behavior dispatches on the executable's file name.
// Compiled once, then copied as wsl.exe / reg.exe / fltMC.exe / powershell.exe / ubuntu.exe
class MockStub
{
    static string Env(string name, string def)
    {
        string v = Environment.GetEnvironmentVariable(name);
        return string.IsNullOrEmpty(v) ? def : v;
    }

    static int EnvInt(string name, int def)
    {
        int n;
        return int.TryParse(Env(name, ""), out n) ? n : def;
    }

    static int Main(string[] args)
    {
        string exe = Path.GetFileNameWithoutExtension(
            System.Reflection.Assembly.GetExecutingAssembly().Location).ToLower();
        string cmdline = Environment.CommandLine;
        string log = Env("MOCK_CALLS", "");
        if (log != "")
        {
            try { File.AppendAllText(log, "[" + exe + "] " + cmdline + "\r\n"); }
            catch { }
        }
        string a0 = args.Length > 0 ? args[0] : "";

        if (exe == "fltmc")
            return EnvInt("MOCK_ADMIN_FAIL", 0);

        if (exe == "reg")
        {
            if (string.Equals(a0, "query", StringComparison.OrdinalIgnoreCase)) return 1;
            if (string.Equals(a0, "add", StringComparison.OrdinalIgnoreCase))
            {
                Console.WriteLine("The operation completed successfully.");
                return 0;
            }
            return 0;
        }

        if (exe == "ubuntu")
            return 0;

        if (exe == "net")
        {
            if (string.Equals(a0, "session", StringComparison.OrdinalIgnoreCase))
                return EnvInt("MOCK_ADMIN_FAIL", 0);
            return 0;
        }

        if (exe == "taskkill" || exe == "timeout")
            return 0;

        if (exe == "wsl")
        {
            if (a0 == "-l") return EnvInt("MOCK_WSL_OK", 0);
            if (a0 == "--install")
            {
                Console.WriteLine("[MOCK] wsl --install triggered: " + cmdline);
                return 0;
            }
            if (a0 == "--manage" || a0 == "--terminate" || a0 == "-d") return 0;
            if (a0 == "-e")
            {
                string a1 = args.Length > 1 ? args[1] : "";
                if (a1 == "whoami")
                {
                    string u = Env("MOCK_WSLUSER", "");
                    if (u == "") return 1;
                    Console.WriteLine(u);
                    return 0;
                }
                if (a1 == "bash")
                {
                    if (cmdline.Contains("grep -q metadata"))
                        return EnvInt("MOCK_WSLCONF", 0);
                    if (cmdline.Contains("sudo tee"))
                    {
                        Console.WriteLine("[MOCK] wsl.conf automount written");
                        return 0;
                    }
                    if (cmdline.Contains("cp "))
                    {
                        Console.WriteLine("[MOCK] script copied into WSL home");
                        return 0;
                    }
                    if (cmdline.Contains("2_ubuntu_setup.sh"))
                    {
                        Console.WriteLine("[MOCK] === 2_ubuntu_setup.sh executed inside Ubuntu ===");
                        return 0;
                    }
                    return 0;
                }
            }
            return 0;
        }

        if (exe == "powershell")
        {
            if (cmdline.Contains("--list --quiet"))
            {
                Console.WriteLine(Env("MOCK_UBUNTU", "NOTFOUND"));
                return 0;
            }
            if (cmdline.Contains("--list --all"))
                return Env("MOCK_UBUNTU", "NOTFOUND") == "FOUND" ? 0 : 1;
            if (cmdline.Contains("Substring"))
            {
                Console.WriteLine(Env("MOCK_SHPATH", ""));
                return 0;
            }
            if (cmdline.Contains("Get-AppxPackage"))
            {
                bool installed = Env("MOCK_CLAUDE", "0") == "1";
                // MOCK_CLAUDE_AFTER=1: not installed on first check, installed on
                // later checks (simulates the user installing Claude mid-run).
                if (!installed && Env("MOCK_CLAUDE_AFTER", "0") == "1")
                {
                    string st = Env("MOCK_STATE", "");
                    if (st != "" && File.Exists(st)) installed = true;
                    else if (st != "") File.WriteAllText(st, "checked-once");
                }
                if (installed)
                    Console.WriteLine("Name : Claude");
                return 0;
            }
            if (cmdline.Contains("ConvertFrom-Json"))
                return 0;
            if (cmdline.Contains("Start-Process"))
                return 0;
            return 0;
        }

        return 0;
    }
}
