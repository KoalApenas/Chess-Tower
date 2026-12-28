# Dot-source this file from the local lab runner. The desktop is never made
# interactive. A failure to create it must stop the test before LÖVE starts.
if (-not ('ChessTower.Lab.PrivateDesktop' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

namespace ChessTower.Lab {
    public static class PrivateDesktop {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct StartupInfo {
            public int cb;
            public string reserved, desktop, title;
            public uint x, y, width, height, columns, rows, fill, flags;
            public ushort show, reservedSize;
            public IntPtr reservedData, stdin, stdout, stderr;
        }
        [StructLayout(LayoutKind.Sequential)]
        struct ProcessInfo {
            public IntPtr process, thread;
            public uint processId, threadId;
        }
        [StructLayout(LayoutKind.Sequential)]
        struct JobLimits {
            public long processTime, jobTime;
            public uint flags;
            public UIntPtr minWorkingSet, maxWorkingSet;
            public uint activeProcesses;
            public UIntPtr affinity;
            public uint priority, scheduling;
            public ulong reads, writes, other, bytesRead, bytesWritten, bytesOther;
            public UIntPtr processMemory, jobMemory, peakProcessMemory, peakJobMemory;
        }
        [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern IntPtr CreateDesktopW(string name, IntPtr device, IntPtr mode,
            uint flags, uint access, IntPtr security);
        [DllImport("user32.dll", SetLastError = true)]
        static extern bool CloseDesktop(IntPtr desktop);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern IntPtr CreateJobObjectW(IntPtr security, string name);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern bool SetInformationJobObject(IntPtr job, int type, ref JobLimits info, int size);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool CreateProcessW(string executable, StringBuilder commandLine,
            IntPtr processSecurity, IntPtr threadSecurity, bool inheritHandles, uint flags,
            IntPtr environment, string directory, ref StartupInfo startup, out ProcessInfo process);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern uint ResumeThread(IntPtr thread);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern uint WaitForSingleObject(IntPtr handle, uint milliseconds);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern bool GetExitCodeProcess(IntPtr process, out uint code);
        [DllImport("kernel32.dll")]
        static extern bool TerminateProcess(IntPtr process, uint code);
        [DllImport("kernel32.dll")]
        static extern bool CloseHandle(IntPtr handle);

        static void Check(bool success, string operation) {
            if (!success) {
                int code = Marshal.GetLastWin32Error();
                throw new Win32Exception(code, operation + ": " + new Win32Exception(code).Message);
            }
        }

        public static uint Run(string exe, string directory, int seconds, bool portable) {
            const uint createNoWindow = 0x08000000, suspended = 4, idlePriority = 0x40;
            const uint killOnJobClose = 0x2000, waitTimeout = 258;
            // Read, create windows and menus, enumerate and write. No switch access.
            const uint desktopAccess = 0x01 | 0x02 | 0x04 | 0x40 | 0x80;
            string name = "ChessTowerLab_" + Guid.NewGuid().ToString("N");
            IntPtr nil = IntPtr.Zero, job = nil;
            IntPtr desk = CreateDesktopW(name, nil, nil, 0, desktopAccess, nil);
            Check(desk != nil, "CreateDesktopW");
            ProcessInfo child = new ProcessInfo();
            bool started = false, assigned = false;
            try {
                // The job also owns Stockfish if the runner exits unexpectedly.
                job = CreateJobObjectW(nil, null);
                Check(job != nil, "CreateJobObjectW");
                JobLimits limits = new JobLimits();
                limits.flags = killOnJobClose;
                Check(SetInformationJobObject(job, 9, ref limits, Marshal.SizeOf(limits)),
                    "JobObjectExtendedLimitInformation");
                StartupInfo info = new StartupInfo();
                info.cb = Marshal.SizeOf(info);
                info.desktop = name;
                string mode = Environment.GetEnvironmentVariable("CT_VISUAL") == "1" ? "--smoke" : "--test";
                string args = portable
                    ? " --test chess run coverage resale impact danger infection response_net net engine"
                    : " . " + mode;
                var command = new StringBuilder("\"" + exe + "\"" + args);
                started = CreateProcessW(exe, command, nil, nil, false,
                    createNoWindow | suspended | idlePriority, nil, directory, ref info, out child);
                Check(started, "CreateProcessW");
                assigned = AssignProcessToJobObject(job, child.process);
                Check(assigned, "AssignProcessToJobObject");
                Check(ResumeThread(child.thread) != uint.MaxValue, "ResumeThread");
                uint wait = WaitForSingleObject(child.process, checked((uint)seconds * 1000));
                if (wait == waitTimeout) throw new TimeoutException("Chess Tower lab timeout");
                Check(wait == 0, "WaitForSingleObject");
                uint code;
                Check(GetExitCodeProcess(child.process, out code), "GetExitCodeProcess");
                return code;
            } finally {
                if (started && !assigned) TerminateProcess(child.process, 1);
                if (job != nil) CloseHandle(job);
                if (started) {
                    CloseHandle(child.thread);
                    CloseHandle(child.process);
                }
                CloseDesktop(desk);
            }
        }
    }
}
'@
}

function Invoke-PrivateChessDesktop {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Executable,
        [Parameter(Mandatory)][string]$WorkingDirectory,
        [ValidateRange(1,86400)][int]$TimeoutSeconds = 180,
        [switch]$Portable
    )
    $exe = Get-Item -LiteralPath $Executable -ErrorAction Stop
    $dir = Get-Item -LiteralPath $WorkingDirectory -ErrorAction Stop
    $expected = if ($Portable) { 'Chess Tower Console.exe' } else { 'lovec.exe' }
    if ($exe.PSIsContainer -or $exe.Name -ne $expected -or -not $dir.PSIsContainer) {
        throw "Expected $expected and the isolated lab directory."
    }
    $code = [ChessTower.Lab.PrivateDesktop]::Run($exe.FullName, $dir.FullName, $TimeoutSeconds, $Portable.IsPresent)
    if ($code -ne 0) { throw "Isolated Chess Tower lab failed (exit $code)." }
    return $code
}
