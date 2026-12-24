# Star Care oleh StarTer
# Semua pemeriksaan berjalan lokal. Internet hanya dipakai untuk mengecek versi baru di GitHub.
param([string[]]$Folder, [int]$Port = 0)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Version = '1.3.1'
# Nomor tetap repo StarTer30/Starcare-bystarter: tidak berubah walau nama akun atau repo diganti
$RepoId = 1509706200
$AppFiles = 'StarCare.ps1', 'tampilan.html', 'Star Care.bat', 'LISENSI-PIHAK-KETIGA.txt'
$script:Quit = $false

$code = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Threading;

public class FileItem {
    public string Path; public long Size; public long Disk; public string Modified; public bool Protected;
    internal long Ticks;
}
public class DupGroup { public long Size; public List<FileItem> Files; }
public class SizeInfo { public long Bytes; public long Count; }

public static class Scanner {
    const int BigMax = 100;
    const long DupMin = 1024 * 1024;
    public static volatile bool Running;
    public static volatile bool Cancel;
    public static volatile string Phase = "idle";
    public static volatile string Current = "";
    public static long Files, Bytes, Skipped, HashDone, HashTotal;
    public static List<FileItem> Big = new List<FileItem>();
    public static List<DupGroup> Dups = new List<DupGroup>();

    static readonly string[] SystemTop = { "windows", "program files", "program files (x86)", "programdata",
        "recovery", "system volume information", "windowsapps", "perflogs", "boot", "efi", "msocache" };

    public static bool IsProtected(string path, string root) {
        string rel = path.Length > root.Length ? path.Substring(root.Length) : "";
        string[] seg = rel.Split(new[] { '\\', '/' }, StringSplitOptions.RemoveEmptyEntries);
        if (seg.Length == 0) return true;
        string top = seg[0].ToLowerInvariant();
        if (top.StartsWith("$") || Array.IndexOf(SystemTop, top) >= 0) return true;
        foreach (string s in seg) if (s.Equals("AppData", StringComparison.OrdinalIgnoreCase)) return true;
        return false;
    }

    public static bool Start(string[] roots) {
        if (Running) return false;
        Running = true; Cancel = false; Phase = "list";
        Files = Bytes = Skipped = HashDone = HashTotal = 0;
        Big = new List<FileItem>(); Dups = new List<DupGroup>();
        Thread t = new Thread(delegate() {
            try { Run(roots); Phase = Cancel ? "cancelled" : "done"; }
            catch (Exception e) { Phase = "error"; Current = e.Message; }
            finally { Running = false; }
        });
        t.IsBackground = true; t.Priority = ThreadPriority.BelowNormal; t.Start();
        return true;
    }

    static FileItem Make(FileInfo f, bool prot, long disk) {
        FileItem i = new FileItem();
        i.Path = f.FullName; i.Size = f.Length; i.Disk = disk; i.Protected = prot;
        i.Ticks = f.LastWriteTimeUtc.Ticks; i.Modified = f.LastWriteTime.ToString("yyyy-MM-dd HH:mm");
        return i;
    }

    static void Run(string[] roots) {
        List<FileItem> big = new List<FileItem>();
        Dictionary<long, List<FileItem>> bySize = new Dictionary<long, List<FileItem>>();
        long floor = 0;
        foreach (string root in roots) {
            Stack<DirectoryInfo> stack = new Stack<DirectoryInfo>();
            stack.Push(new DirectoryInfo(root));
            while (stack.Count > 0 && !Cancel) {
                DirectoryInfo d = stack.Pop();
                Current = d.FullName;
                try {
                    foreach (FileSystemInfo e in d.EnumerateFileSystemInfos()) {
                        if (Cancel) break;
                        try {
                            FileAttributes a = e.Attributes;
                            DirectoryInfo sub = e as DirectoryInfo;
                            // 0x441000: file cloud (OneDrive dll) yang belum diunduh; jangan dibaca
                            if (((int)a & 0x441000) != 0 && sub == null) continue;
                            if (sub != null) {
                                // OneDrive memakai reparse point juga, jadi hanya junction/symlink yang dilewati
                                if ((a & FileAttributes.ReparsePoint) != 0 && !IsCloudFolder(sub.FullName)) continue;
                                stack.Push(sub); continue;
                            }
                            FileInfo f = (FileInfo)e;
                            long len = f.Length;
                            // File sparse (0x200) dan terkompresi (0x800) memakai ruang lebih kecil dari ukuran tercatat
                            long disk = ((int)a & 0xA00) != 0 ? Native.DiskSize(f.FullName, len) : len;
                            Files++; Bytes += disk;
                            if (len < DupMin && disk <= floor) continue;
                            bool prot = IsProtected(f.FullName, root) || (a & FileAttributes.System) != 0;
                            FileItem item = Make(f, prot, disk);
                            if (disk > floor || big.Count < BigMax) {
                                big.Add(item);
                                if (big.Count >= BigMax * 4) {
                                    big = big.OrderByDescending(x => x.Disk).Take(BigMax).ToList();
                                    floor = big[big.Count - 1].Disk;
                                }
                            }
                            if (len >= DupMin && !prot) {
                                List<FileItem> l;
                                if (!bySize.TryGetValue(len, out l)) { l = new List<FileItem>(); bySize[len] = l; }
                                l.Add(item);
                            }
                        } catch (Exception) { Skipped++; }
                    }
                } catch (Exception) { Skipped++; }
            }
        }
        Big = big.OrderByDescending(x => x.Disk).Take(BigMax).ToList();
        if (Cancel) return;

        Phase = "hash";
        List<List<FileItem>> cand = bySize.Values.Where(l => l.Count > 1).ToList();
        HashTotal = cand.Sum(l => (long)l.Count);
        List<DupGroup> dups = new List<DupGroup>();
        foreach (List<FileItem> l in cand) {
            foreach (List<FileItem> q in Split(l, false)) {
                foreach (List<FileItem> g in Split(q, true)) {
                    DupGroup dg = new DupGroup();
                    dg.Size = g[0].Size; dg.Files = g.OrderBy(x => x.Ticks).ToList();
                    dups.Add(dg);
                }
            }
            HashDone += l.Count;
            if (Cancel) break;
        }
        Dups = dups.OrderByDescending(g => Waste(g)).ToList();
    }

    public static long Waste(DupGroup g) { return g.Files.Skip(1).Sum(f => f.Disk); }
    public static long TotalWaste() { return Dups.Sum(g => Waste(g)); }

    // Urutan dihitung dari seluruh kelompok, bukan hanya yang sedang tampil. Files selalu urut dari yang terlama.
    public static DupGroup[] TopDups(string sort, int n) {
        IEnumerable<DupGroup> q;
        switch (sort) {
            case "besar": q = Dups.OrderByDescending(g => g.Size); break;
            case "kecil": q = Dups.OrderBy(g => g.Size); break;
            case "baru": q = Dups.OrderByDescending(g => g.Files[g.Files.Count - 1].Ticks); break;
            case "lama": q = Dups.OrderBy(g => g.Files[0].Ticks); break;
            default: q = Dups.OrderByDescending(g => Waste(g)); break;
        }
        return q.Take(Math.Max(1, Math.Min(n, 2000))).ToArray();
    }

    static List<List<FileItem>> Split(List<FileItem> l, bool full) {
        Dictionary<string, List<FileItem>> m = new Dictionary<string, List<FileItem>>();
        foreach (FileItem i in l) {
            if (Cancel) break;
            Current = i.Path;
            string h;
            try { h = Hash(i.Path, i.Size, full); } catch (Exception) { Skipped++; continue; }
            if (h == null) continue;
            List<FileItem> x;
            if (!m.TryGetValue(h, out x)) { x = new List<FileItem>(); m[h] = x; }
            x.Add(i);
        }
        return m.Values.Where(x => x.Count > 1).ToList();
    }

    static string Hash(string path, long size, bool full) {
        byte[] buf = new byte[full ? 1 << 20 : 1 << 16];
        using (FileStream s = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 4096, FileOptions.SequentialScan))
        using (SHA256 sha = SHA256.Create()) {
            int n;
            if (full) {
                while ((n = s.Read(buf, 0, buf.Length)) > 0) {
                    if (Cancel) return null;
                    sha.TransformBlock(buf, 0, n, null, 0);
                }
            } else {
                n = s.Read(buf, 0, buf.Length); sha.TransformBlock(buf, 0, n, null, 0);
                s.Seek(-Math.Min(size, buf.Length), SeekOrigin.End);
                n = s.Read(buf, 0, buf.Length); sha.TransformBlock(buf, 0, n, null, 0);
            }
            sha.TransformFinalBlock(buf, 0, 0);
            return BitConverter.ToString(sha.Hash);
        }
    }

    static bool Same(FileItem i) {
        FileInfo f = new FileInfo(i.Path);
        return f.Exists && f.Length == i.Size && f.LastWriteTimeUtc.Ticks == i.Ticks;
    }

    // Hanya file dari hasil scan yang boleh dihapus. Mengembalikan null bila berhasil.
    public static string Remove(string path, bool dup) {
        if (Running) return "Pemindaian masih berjalan.";
        FileItem item = null;
        if (dup) {
            DupGroup g = Dups.FirstOrDefault(x => x.Files.Any(f => f.Path == path));
            if (g == null) return "File tidak ada di hasil scan.";
            item = g.Files.First(f => f.Path == path);
            if (!g.Files.Any(f => f.Path != path && Same(f))) return "Ini salinan terakhir, jadi tidak dihapus.";
        } else {
            item = Big.FirstOrDefault(f => f.Path == path);
            if (item == null) return "File tidak ada di hasil scan.";
        }
        if (item.Protected) return "File sistem atau aplikasi, tidak boleh dihapus dari sini.";
        if (!Same(item)) return "File sudah berubah atau hilang. Pindai ulang dulu.";
        string err = Native.Recycle(path);
        if (err != null) return err;
        Big = Big.Where(f => f.Path != path).ToList();
        foreach (DupGroup g in Dups) g.Files = g.Files.Where(f => f.Path != path).ToList();
        Dups = Dups.Where(g => g.Files.Count > 1).ToList();
        return null;
    }

    public static bool Known(string path) {
        return Big.Any(f => f.Path == path) || Dups.Any(g => g.Files.Any(f => f.Path == path));
    }

    static bool IsCloudFolder(string p) {
        string o = Environment.GetEnvironmentVariable("OneDrive");
        return !String.IsNullOrEmpty(o) && (p + "\\").StartsWith(o.TrimEnd('\\') + "\\", StringComparison.OrdinalIgnoreCase);
    }

    public static SizeInfo Measure(string dir) { SizeInfo r = new SizeInfo(); Walk(new DirectoryInfo(dir), r, false, DateTime.MinValue); return r; }
    public static SizeInfo CleanOld(string dir, int hours) { SizeInfo r = new SizeInfo(); Walk(new DirectoryInfo(dir), r, true, DateTime.UtcNow.AddHours(-hours)); return r; }

    static void Walk(DirectoryInfo d, SizeInfo r, bool delete, DateTime before) {
        FileSystemInfo[] items;
        try { items = d.GetFileSystemInfos(); } catch (Exception) { return; }
        foreach (FileSystemInfo e in items) {
            try {
                if ((e.Attributes & FileAttributes.ReparsePoint) != 0) continue;
                DirectoryInfo sub = e as DirectoryInfo;
                if (sub != null) {
                    bool old = sub.LastWriteTimeUtc < before;
                    Walk(sub, r, delete, before);
                    if (delete && old) sub.Delete(false); // gagal bila tidak kosong
                    continue;
                }
                FileInfo f = (FileInfo)e;
                long len = f.Length;
                if (delete) {
                    if (f.LastWriteTimeUtc >= before || f.CreationTimeUtc >= before) continue;
                    f.Delete();
                }
                r.Bytes += len; r.Count++;
            } catch (Exception) { }
        }
    }
}

public static class Native {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern uint GetCompressedFileSizeW(string path, out uint high);
    public static long DiskSize(string path, long fallback) {
        try {
            uint hi; uint lo = GetCompressedFileSizeW(path, out hi);
            if (lo == 0xFFFFFFFF && Marshal.GetLastWin32Error() != 0) return fallback;
            return ((long)hi << 32) | lo;
        } catch (Exception) { return fallback; }
    }

    static long pIdle, pTotal;
    [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
    [StructLayout(LayoutKind.Sequential)]
    struct MEMORYSTATUSEX { public uint len; public uint load; public ulong total, avail, pt, pa, vt, va, ve; }
    [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx(ref MEMORYSTATUSEX m);

    // Beban prosesor sejak panggilan terakhir, dalam persen
    public static int Cpu() {
        long i, k, u; GetSystemTimes(out i, out k, out u);
        long dt = k + u - pTotal, di = i - pIdle; pTotal = k + u; pIdle = i;
        return dt <= 0 ? 0 : (int)Math.Max(0, Math.Min(100, 100 - 100 * di / dt));
    }
    public static int Ram() {
        MEMORYSTATUSEX m = new MEMORYSTATUSEX(); m.len = (uint)Marshal.SizeOf(typeof(MEMORYSTATUSEX));
        GlobalMemoryStatusEx(ref m); return (int)m.load;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct SHFILEOPSTRUCT {
        public IntPtr hwnd; public uint wFunc; public string pFrom; public string pTo; public ushort fFlags;
        [MarshalAs(UnmanagedType.Bool)] public bool fAnyOperationsAborted;
        public IntPtr hNameMappings; public string lpszProgressTitle;
    }
    [StructLayout(LayoutKind.Sequential)]
    struct SHQUERYRBINFO { public int cbSize; public long i64Size; public long i64NumItems; }

    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHFileOperation(ref SHFILEOPSTRUCT op);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHQueryRecycleBin(string root, ref SHQUERYRBINFO info);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHEmptyRecycleBin(IntPtr hwnd, string root, uint flags);

    public static string Recycle(string path) {
        SHFILEOPSTRUCT op = new SHFILEOPSTRUCT();
        op.wFunc = 3; op.pFrom = path + "\0\0";
        // ALLOWUNDO | NOCONFIRMATION | WANTNUKEWARNING: Windows tetap bertanya bila file tidak muat di Recycle Bin
        op.fFlags = 0x0040 | 0x0010 | 0x4000;
        int rc = SHFileOperation(ref op);
        if (op.fAnyOperationsAborted) return "Dibatalkan.";
        if (rc != 0 || File.Exists(path)) return "Gagal dipindahkan. File mungkin sedang dipakai.";
        return null;
    }
    public static SizeInfo BinInfo() {
        SHQUERYRBINFO i = new SHQUERYRBINFO(); i.cbSize = Marshal.SizeOf(typeof(SHQUERYRBINFO));
        SizeInfo r = new SizeInfo();
        if (SHQueryRecycleBin(null, ref i) == 0) { r.Bytes = i.i64Size; r.Count = i.i64NumItems; }
        return r;
    }
    public static void EmptyBin() { SHEmptyRecycleBin(IntPtr.Zero, null, 7); }
}
'@
if (-not ('Scanner' -as [type])) { Add-Type -TypeDefinition $code }

function Try-Get([scriptblock]$b) { try { & $b } catch { $null } }

function Get-Drives {
    if ($Folder) { return @($Folder | ForEach-Object { @{ id = $_; root = $_; label = ''; size = 0; free = 0 } }) }
    @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Where-Object Size | ForEach-Object {
        @{ id = $_.DeviceID; root = $_.DeviceID + '\'; label = [string]$_.VolumeName; size = [long]$_.Size; free = [long]$_.FreeSpace } })
}

function Get-Battery {
    $w = Try-Get { Get-CimInstance Win32_Battery | Select-Object -First 1 }
    if (-not $w) { return $null }
    $r = @{ percent = [int]$w.EstimatedChargeRemaining; plugged = (@(1, 4, 5) -notcontains [int]$w.BatteryStatus); design = 0; full = 0; cycles = 0 }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('starcare-' + [guid]::NewGuid().ToString('N') + '.xml')
    try {
        $null = powercfg /batteryreport /xml /output $tmp 2>&1
        $x = New-Object System.Xml.XmlDocument; $x.Load($tmp)
        foreach ($b in $x.GetElementsByTagName('Battery')) {
            if ($b.DesignCapacity) {
                $r.design += [long]$b.DesignCapacity; $r.full += [long]$b.FullChargeCapacity
                $r.cycles = [Math]::Max($r.cycles, [int]$b.CycleCount)
            }
        }
    } catch { } finally { if (Test-Path $tmp) { Remove-Item $tmp -Force } }
    $r
}

function Get-Health {
    $os = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $cs = Try-Get { Get-CimInstance Win32_ComputerSystem }
    $av = Try-Get { @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct) }
    $avOn = $null
    if ($av) { $avOn = [bool](@($av | Where-Object { [int]$_.productState -band 0x1000 }).Count) }
    $phys = Try-Get { @(Get-PhysicalDisk | ForEach-Object { @{ name = [string]$_.FriendlyName; type = [string]$_.MediaType; health = [string]$_.HealthStatus; size = [long]$_.Size } }) }
    @{
        user = [string]$env:USERNAME; version = $Version
        model = ("{0} {1}" -f $cs.Manufacturer, $cs.Model).Trim(); os = [string]$os.Caption
        cpu = ([string]$cpu.Name).Trim(); load = [int]$cpu.LoadPercentage
        ramTotal = [long]$os.TotalVisibleMemorySize * 1024; ramFree = [long]$os.FreePhysicalMemory * 1024
        uptimeHours = [Math]::Round(((Get-Date) - $os.LastBootUpTime).TotalHours, 1)
        antivirus = $avOn; physical = @($phys | Where-Object { $_ }); drives = @(Get-Drives); battery = Get-Battery
    }
}

function Get-JunkDefs {
    $l = $env:LOCALAPPDATA
    @(
        @{ id = 'temp'; name = 'File sementara kamu'; path = [IO.Path]::GetTempPath(); clean = $true; note = 'Yang dihapus hanya file berumur lebih dari 24 jam.' }
        @{ id = 'wintemp'; name = 'File sementara Windows'; path = "$env:windir\Temp"; clean = $true; note = 'Sebagian mungkin butuh izin administrator dan akan dilewati.' }
        @{ id = 'dumps'; name = 'Laporan aplikasi crash'; path = "$l\CrashDumps"; clean = $true; note = 'Aman dihapus bila tidak sedang melacak error.' }
        @{ id = 'update'; name = 'Sisa unduhan Windows Update'; path = "$env:windir\SoftwareDistribution\Download"; clean = $false; note = 'Hapus lewat Pembersihan Disk Windows.' }
        @{ id = 'chrome'; name = 'Cache Chrome'; path = "$l\Google\Chrome\User Data\Default\Cache"; clean = $false; note = 'Hapus lewat pengaturan Chrome.' }
        @{ id = 'edge'; name = 'Cache Edge'; path = "$l\Microsoft\Edge\User Data\Default\Cache"; clean = $false; note = 'Hapus lewat pengaturan Edge.' }
    )
}

function Get-Junk {
    $out = @()
    $bin = Try-Get { [Native]::BinInfo() }
    if ($bin) { $out += @{ id = 'bin'; name = 'Recycle Bin'; bytes = $bin.Bytes; count = $bin.Count; clean = $true; note = 'Dihapus permanen, tidak bisa dikembalikan.' } }
    foreach ($d in Get-JunkDefs) {
        if (Test-Path -LiteralPath $d.path) {
            $m = [Scanner]::Measure($d.path)
            $out += @{ id = $d.id; name = $d.name; bytes = $m.Bytes; count = $m.Count; clean = $d.clean; note = $d.note }
        }
    }
    @{ items = @($out) }
}

function Invoke-Clean([string]$id) {
    if ($id -eq 'bin') {
        $b = [Native]::BinInfo(); [Native]::EmptyBin(); $a = [Native]::BinInfo()
        return @{ bytes = $b.Bytes - $a.Bytes; count = $b.Count - $a.Count }
    }
    $d = Get-JunkDefs | Where-Object { $_.id -eq $id -and $_.clean }
    if (-not $d) { throw 'Lokasi tidak dikenal.' }
    $r = [Scanner]::CleanOld($d.path, 24)
    @{ bytes = $r.Bytes; count = $r.Count }
}

function Get-Scan([bool]$results, $q) {
    $r = @{
        running = [Scanner]::Running; phase = [Scanner]::Phase; current = [Scanner]::Current
        files = [Scanner]::Files; bytes = [Scanner]::Bytes; skipped = [Scanner]::Skipped
        hashDone = [Scanner]::HashDone; hashTotal = [Scanner]::HashTotal
    }
    if ($results -and -not $r.running) {
        $n = if ($q.limit) { [int]$q.limit } else { 200 }
        $r.waste = [Scanner]::TotalWaste(); $r.dupTotal = [Scanner]::Dups.Count
        $r.big = @([Scanner]::Big); $r.dups = @([Scanner]::TopDups([string]$q.sort, $n))
    }
    $r
}

function Get-Release {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $r = Invoke-RestMethod -Uri "https://api.github.com/repositories/$RepoId/releases/latest" -Headers @{ 'User-Agent' = 'StarCare' } -TimeoutSec 8
    $v = ([string]$r.tag_name) -replace '^v', ''
    $a = @($r.assets | Where-Object { $_.name -eq 'StarCare.zip' })[0]
    @{ version = $v; newer = ([version]$v -gt [version]$Version); notes = [string]$r.body; url = [string]$a.browser_download_url; digest = [string]$a.digest }
}

function Get-Update {
    # Gagal mengecek (offline, repo privat) bukan masalah bagi pengguna
    try { $r = Get-Release; @{ newer = $r.newer; version = $r.version; notes = $r.notes } } catch { @{ newer = $false } }
}

function Install-Update {
    if ([Scanner]::Running) { throw 'Tunggu pemindaian selesai dulu.' }
    $r = Get-Release
    if (-not $r.newer) { throw 'Sudah memakai versi terbaru.' }
    if ($r.url -notmatch '^https://github\.com/[A-Za-z0-9-]+/[A-Za-z0-9._-]+/releases/download/v[0-9.]+/StarCare\.zip$') { throw 'Alamat unduhan tidak dikenal.' }
    if ($r.digest -notmatch '^sha256:[0-9a-f]{64}$') { throw 'Sidik jari berkas pembaruan tidak tersedia.' }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('starcare-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $tmp
    try {
        $zip = Join-Path $tmp 'StarCare.zip'
        Invoke-WebRequest -Uri $r.url -OutFile $zip -UseBasicParsing -TimeoutSec 120
        $hash = 'sha256:' + (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($hash -ne $r.digest) { throw 'Berkas pembaruan rusak, jadi tidak dipasang.' }
        Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $tmp 'isi')
        $src = Join-Path (Join-Path $tmp 'isi') 'StarCare'
        foreach ($f in $AppFiles) { if (-not (Test-Path -LiteralPath (Join-Path $src $f))) { throw 'Isi pembaruan tidak lengkap, jadi tidak dipasang.' } }
        $old = Join-Path $tmp 'lama'; $null = New-Item -ItemType Directory -Path $old
        foreach ($f in $AppFiles) { $p = Join-Path $PSScriptRoot $f; if (Test-Path -LiteralPath $p) { Copy-Item -LiteralPath $p -Destination $old } }
        try { foreach ($f in $AppFiles) { Copy-Item -LiteralPath (Join-Path $src $f) -Destination $PSScriptRoot -Force } }
        catch { Get-ChildItem -LiteralPath $old | Copy-Item -Destination $PSScriptRoot -Force; throw 'Gagal mengganti berkas. Versi lama tetap dipakai.' }
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    # Perbarui nomor versi di daftar aplikasi Windows bila dipasang lewat installer
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\StarCare'
    try { if (Test-Path $key) { Set-ItemProperty -Path $key -Name DisplayVersion -Value $r.version } } catch { }
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + (Join-Path $PSScriptRoot 'StarCare.ps1') + '"')
    $script:Quit = $true
    @{ version = $r.version }
}

function Invoke-Api([string]$path, $b) {
    switch ($path) {
        '/api/ping' { @{ ok = $true } }
        '/api/live' { @{ cpu = [Native]::Cpu(); ram = [Native]::Ram() } }
        '/api/health' { Get-Health }
        '/api/junk' { Get-Junk }
        '/api/update-check' { Get-Update }
        '/api/update' { Install-Update }
        '/api/clean' { Invoke-Clean ([string]$b.id) }
        '/api/cleanmgr' { Start-Process cleanmgr.exe; @{ ok = $true } }
        '/api/scan' {
            $roots = @(Get-Drives | Where-Object { @($b.drives) -contains $_.id } | ForEach-Object { $_.root })
            if (-not $roots) { throw 'Pilih minimal satu disk.' }
            @{ ok = [Scanner]::Start([string[]]$roots) }
        }
        '/api/cancel' { [Scanner]::Cancel = $true; @{ ok = $true } }
        '/api/status' { Get-Scan $false }
        '/api/results' { Get-Scan $true $b }
        '/api/open' {
            if (-not [Scanner]::Known([string]$b.path)) { throw 'File tidak ada di hasil scan.' }
            Start-Process explorer.exe -ArgumentList ('/select,"' + $b.path + '"'); @{ ok = $true }
        }
        '/api/remove' {
            $ok = 0; $errs = @()
            foreach ($p in @($b.paths)) {
                $e = [Scanner]::Remove([string]$p, [bool]$b.dup)
                if ([string]::IsNullOrEmpty($e)) { $ok++ } else { $errs += @{ path = $p; error = $e } }
            }
            @{ removed = $ok; errors = @($errs) }
        }
        default { throw 'Tidak dikenal.' }
    }
}

# Server hanya bisa diakses dari laptop ini, dan setiap permintaan wajib membawa kunci acak.
if (-not $Port) {
    $t = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Loopback, 0)
    $t.Start(); $Port = $t.LocalEndpoint.Port; $t.Stop()
}
$token = [guid]::NewGuid().ToString('N')
$listener = New-Object Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()
$url = "http://localhost:$Port/?k=$token"
try { Start-Process msedge.exe -ArgumentList "--app=$url", '--window-size=1440,920' } catch { Start-Process $url }

$html = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'tampilan.html'), [Text.Encoding]::UTF8)
$idle = 0
try {
    $task = $listener.GetContextAsync()
    while ($idle -lt 180 -and -not $script:Quit) {   # berhenti sendiri sekitar 3 menit setelah jendela ditutup
        if (-not $task.Wait(1000)) { $idle++; continue }
        $idle = 0; $c = $task.Result; $task = $listener.GetContextAsync()
        $type = 'application/json; charset=utf-8'; $status = 200
        try {
            $p = $c.Request.Url.AbsolutePath
            if ($p -eq '/' -and $c.Request.QueryString['k'] -eq $token) { $type = 'text/html; charset=utf-8'; $text = $html }
            elseif ($c.Request.HttpMethod -eq 'POST' -and $c.Request.Headers['X-Key'] -eq $token) {
                $sr = New-Object IO.StreamReader ($c.Request.InputStream, [Text.Encoding]::UTF8)
                $raw = $sr.ReadToEnd(); $body = if ($raw) { $raw | ConvertFrom-Json } else { $null }
                $text = Invoke-Api $p $body | ConvertTo-Json -Depth 6 -Compress
            }
            else { $status = 403; $text = '{"error":"Ditolak"}' }
        } catch { $status = 500; $text = @{ error = $_.Exception.Message } | ConvertTo-Json -Compress }
        try {
            $bytes = [Text.Encoding]::UTF8.GetBytes([string]$text)
            $c.Response.StatusCode = $status; $c.Response.ContentType = $type
            $c.Response.Headers['Cache-Control'] = 'no-store'
            $c.Response.OutputStream.Write($bytes, 0, $bytes.Length); $c.Response.Close()
        } catch { }
    }
} finally { [Scanner]::Cancel = $true; $listener.Close() }
