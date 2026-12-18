// Built with the .NET Framework compiler bundled with Windows.
using System;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Diagnostics;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Windows.Forms;

class Updater {
    const string App = "Path of Building-PoE2.exe";
    const string Repo = "https://github.com/498531626/PathOfBuilding-PoE2-ZH/releases/download/";
    static readonly Regex Version = new Regex(@"\Av\d{1,8}\.\d{1,8}\.\d{1,8}-zh\.\d{1,8}\z");
    static readonly Regex Allowed = new Regex(@"\A(?:(?:Assets|Data|TreeData|SimpleGraphic|Classes|Modules|lua|Localization)/.+|[a-zA-Z0-9_.+-]+\.dll|Update-v\d+\.\d+\.\d+-zh\.\d+\.exe|Path of Building-PoE2\.exe|Update\.exe|(?:GameVersions|Launch|LaunchServer|UpdateApply|UpdateCheck)\.lua|manifest\.xml|LICENSE\.md|(?:changelog|help)\.txt)\z");
    static string Target(string root, string name) {
        if (!Allowed.IsMatch(name) || name.Contains("\\") || name.Contains(":") ||
            name.StartsWith("SimpleGraphic/Screenshots/",StringComparison.OrdinalIgnoreCase))
            throw new InvalidDataException("文件不属于程序目录");
        foreach (string part in name.Split('/')) {
            if (part.Length==0 || part.TrimEnd(' ','.')!=part || part.IndexOfAny(Path.GetInvalidFileNameChars())>=0)
                throw new InvalidDataException("文件名无效");
            root = Path.Combine(root,part);
            if ((Directory.Exists(root)||File.Exists(root)) && (File.GetAttributes(root)&FileAttributes.ReparsePoint)!=0)
                throw new InvalidDataException("不能写入链接目录");
        }
        return root;
    }
    public static string Digest(string file) {
        using (var hash=SHA256.Create())
        using (var stream=File.OpenRead(file))
            return BitConverter.ToString(hash.ComputeHash(stream)).Replace("-","").ToLowerInvariant();
    }
    public static void Install(string root,string folder,string tag,string hash) {
        string zip=Path.Combine(folder,"package.zip");
        if (!Version.IsMatch(tag) || Digest(zip)!=hash) throw new InvalidDataException("压缩包校验失败");
        string stage=Path.Combine(folder,"new"), backup=Path.Combine(folder,"previous");
        var paths=new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        long size=0;
        using (ZipArchive archive=ZipFile.OpenRead(zip)) {
            foreach (var entry in archive.Entries) {
                string name=entry.FullName;
                if (entry.Name.Length==0) continue;
                size+=entry.Length;
                if (size>3000000000L || !paths.Add(name)) throw new InvalidDataException("文件重复或过大");
                Target(root,name);
                string dst=Target(stage,name);
                Directory.CreateDirectory(Path.GetDirectoryName(dst));
                entry.ExtractToFile(dst);
            }
        }
        foreach (string required in new[]{App,"Launch.lua","manifest.xml","Modules/ChineseUpdate.lua","Update-"+tag+".exe"})
            if (!paths.Contains(required)) throw new InvalidDataException("安装包不完整");
        if (!File.ReadAllText(Target(stage,"Modules/ChineseUpdate.lua")).Contains("version = \""+tag+"\""))
            throw new InvalidDataException("版本与安装包不一致");
        var applied=new Stack<string>();
        try {
            foreach (string name in paths) {
                string dst=Target(root,name), src=Target(stage,name), old=Target(backup,name);
                Directory.CreateDirectory(Path.GetDirectoryName(dst));
                if (File.Exists(dst)) {
                    Directory.CreateDirectory(Path.GetDirectoryName(old));
                    File.Replace(src,dst,old);
                } else File.Move(src,dst);
                applied.Push(name);
            }
        } catch {
            while (applied.Count>0) {
                string name=applied.Pop(),dst=Target(root,name),old=Target(backup,name);
                if (File.Exists(old)) File.Replace(old,dst,null);
                else File.Move(dst,Target(stage,name));
            }
            throw;
        }
    }
    [STAThread]
    static int Main(string[] args) {
        if (args.Length!=3 || !Version.IsMatch(args[0]) || !Regex.IsMatch(args[1],@"\A[a-f0-9]{64}\z")) return 2;
        string root=AppDomain.CurrentDomain.BaseDirectory;
        string temp=Path.Combine(root,".zh-stage-"+Guid.NewGuid().ToString("N"));
        string tag=args[0];
        try {
            try {
                using (var app=Process.GetProcessById(int.Parse(args[2])))
                    if (!app.WaitForExit(60000)) return 3;
            } catch (ArgumentException) { }
            Directory.CreateDirectory(temp);
            ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
            using (var client=new WebClient()) {
                client.Headers.Add("User-Agent","PoB2-zh-CN");
                client.DownloadFile(Repo+tag+"/PoB2-zh-CN-"+tag+".zip",Path.Combine(temp,"package.zip"));
            }
            Install(root,temp,tag,args[1]);
            Directory.Delete(temp,true);
        } catch (Exception e) {
            MessageBox.Show("更新未完成。请检查网络和磁盘空间。\n"+e.Message+"\n暂存目录："+temp,"汉化版更新");
        }
        Process.Start(new ProcessStartInfo(Path.Combine(root,App)){WorkingDirectory=root});
        return 0;
    }
}
