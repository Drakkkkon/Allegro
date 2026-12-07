// Ставит иконку и название в Аллегро.exe (без Wine): node seticon.mjs путь.exe icon.ico версия
import * as ResEdit from 'resedit';
import fs from 'fs';
const [exe, ico, ver] = process.argv.slice(2);
const data = fs.readFileSync(exe);
const e = ResEdit.NtExecutable.from(data, { ignoreCert: true });
const res = ResEdit.NtExecutableResource.from(e);
const icon = ResEdit.Data.IconFile.from(fs.readFileSync(ico));
ResEdit.Resource.IconGroupEntry.replaceIconsForResource(res.entries, 1, 1033, icon.icons.map(i => i.data));
const vi = ResEdit.Resource.VersionInfo.fromEntries(res.entries)[0];
const [a, b, c] = ver.split('.').map(Number);
vi.setFileVersion(a, b, c, 0, 1033); vi.setProductVersion(a, b, c, 0, 1033);
vi.setStringValues({ lang: 1033, codepage: 1200 }, { ProductName: 'Аллегро', FileDescription: 'Аллегро', CompanyName: 'Drakkkkon', OriginalFilename: 'Аллегро.exe', InternalName: 'Allegro', ProductVersion: ver, FileVersion: ver });
vi.outputToResourceEntries(res.entries);
res.outputResource(e);
fs.writeFileSync(exe, Buffer.from(e.generate()));
console.log('иконка поставлена');
