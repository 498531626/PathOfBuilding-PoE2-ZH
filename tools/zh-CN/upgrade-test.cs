using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text.RegularExpressions;

// Only works on a new, isolated copy created inside a unique temporary directory.
class UpgradeTest {
    static void Main(string[] args) {
        string archive=Path.GetFullPath(args[0]);
        string root=Path.Combine(Path.GetTempPath(),"pob-zh-full-"+Guid.NewGuid().ToString("N"));
        string work=Path.Combine(root,"QA");
        string version="Modules/ChineseUpdate.lua";
        Directory.CreateDirectory(root);
        bool fromRelease=args.Length==2;
        ZipFile.ExtractToDirectory(fromRelease ? Path.GetFullPath(args[1]) : archive,root);
        Directory.CreateDirectory(work);
        Directory.CreateDirectory(Path.Combine(root,"Builds"));
        File.WriteAllText(Path.Combine(root,"Builds","example.xml"),"<sample/>");
        File.WriteAllText(Path.Combine(root,"Settings.xml"),"<settings/>");
        string marker=Path.Combine(root,version);
        string text=File.ReadAllText(marker);
        var pattern=new Regex(@"v\d+\.\d+\.\d+-zh\.\d+");
        string tag=pattern.Match(Path.GetFileName(archive)).Value;
        string old=pattern.Match(text).Value;
        if (!fromRelease) {
            old="v0.0.0-zh.0";
            File.WriteAllText(marker,text.Replace(tag,old));
            File.Move(Path.Combine(root,"Update-"+tag+".exe"),Path.Combine(root,"Update-"+old+".exe"));
        }
        if (old=="" || old==tag || !File.Exists(Path.Combine(root,"Update-"+old+".exe")))
            throw new InvalidDataException("Invalid previous release");
        File.Copy(archive,Path.Combine(work,"package.zip"));
        Updater.Install(root,work,tag,Updater.Digest(archive));
        int checkedFiles=0;
        using(var zip=ZipFile.OpenRead(archive)) {
            foreach(var part in zip.Entries.Where(x=>x.Name.Length>0)) {
                using(var stream=part.Open())
                using(var sha=System.Security.Cryptography.SHA256.Create()) {
                    string hash=BitConverter.ToString(sha.ComputeHash(stream)).Replace("-","").ToLowerInvariant();
                    if(hash!=Updater.Digest(Path.Combine(root,part.FullName))) throw new Exception(part.FullName);
                }
                checkedFiles++;
            }
        }
        if(File.ReadAllText(Path.Combine(root,"Builds","example.xml"))!="<sample/>" ||
           File.ReadAllText(Path.Combine(root,"Settings.xml"))!="<settings/>") throw new Exception("User data changed");
        Console.WriteLine("PASS "+old+" -> "+tag+" files="+checkedFiles+" settings and builds unchanged");
        Directory.Delete(root,true);
    }
}
