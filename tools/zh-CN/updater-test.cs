using System;
using System.IO;
using System.IO.Compression;
class Checks {
    const string tag="v0.26.0-zh.2";
    static void Case(string mode) {
        string root=Path.Combine(Path.GetTempPath(),"pob-qa-"+Guid.NewGuid().ToString("N"));
        string work=Path.Combine(root,"stage"), src=Path.Combine(root,"fake");
        Directory.CreateDirectory(work);
        Directory.CreateDirectory(Path.Combine(root,"Builds"));
        File.WriteAllText(Path.Combine(root,"Builds","sample.xml"),"keep");
        File.WriteAllText(Path.Combine(root,"Settings.xml"),"keep");
        File.WriteAllText(Path.Combine(root,"Launch.lua"),"old");
        Directory.CreateDirectory(Path.Combine(src,"Modules"));
        foreach(string name in new[]{"Launch.lua","manifest.xml","Path of Building-PoE2.exe","Update-"+tag+".exe"})
            File.WriteAllText(Path.Combine(src,name),"new");
        File.WriteAllText(Path.Combine(src,"Modules","ChineseUpdate.lua"),"version = \""+tag+"\"");
        string zip=Path.Combine(work,"package.zip");
        using (ZipArchive z=ZipFile.Open(zip,ZipArchiveMode.Create)) {
            foreach(string file in Directory.GetFiles(src,"*",SearchOption.AllDirectories))
                z.CreateEntryFromFile(file,file.Substring(src.Length+1).Replace('\\','/'));
            if(mode=="path") z.CreateEntry("Data/../../bad");
            if(mode=="settings") z.CreateEntry("Settings.xml");
        }
        if(mode=="locked") Directory.CreateDirectory(Path.Combine(root,"Modules","ChineseUpdate.lua"));
        if(mode=="interrupted") File.WriteAllText(zip,"incomplete");
        bool ok=false;
        try { Updater.Install(root,work,tag,mode=="hash" ? "bad" : Updater.Digest(zip)); ok=true; }
        catch(IOException) { }
        catch(InvalidDataException) { }
        if(ok!=(mode=="success") ||
           File.ReadAllText(Path.Combine(root,"Launch.lua"))!=(ok?"new":"old") ||
           File.ReadAllText(Path.Combine(root,"Builds","sample.xml"))!="keep" ||
           File.ReadAllText(Path.Combine(root,"Settings.xml"))!="keep" ||
           (!ok && File.Exists(Path.Combine(root,"manifest.xml")))) throw new Exception(mode);
        Console.WriteLine("PASS "+mode);
        Directory.Delete(root,true);
    }
    static void Main() {
        foreach(string mode in new[]{"success","path","settings","interrupted","locked","hash"}) Case(mode);
    }
}
