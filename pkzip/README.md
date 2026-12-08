# PKZIP 2.04g

**PKWARE's shareware package of PKZIP 2.04g for DOS, unaltered, for unpacking TAG's archives on a DOS machine.**

TAG's archives are zip files, and TAG's installer, `INSTALL.EXE`, needs `PKUNZIP.EXE` to unpack them.
`pkz204g.exe` is a self-extracting archive of PKZIP 2.04g, whose files are dated 1 February 1993: it unpacks `PKZIP.EXE`, `PKUNZIP.EXE` and the other programs and documentation of the package into the current folder.
PKZIP is PKWARE's, under the terms in [LICENSE.md](LICENSE.md), not under TAG200's license.
It is shareware: if you use it regularly, the package's SHAREWAR.DOC encourages you to register it with PKWARE.

This copy is from IBM's public file server, at https://public.dhe.ibm.com/eserver/iseries/products/netware/utilities/pkz204g.exe.
To check it, run `sha256sum -c SHA256SUMS` in this folder.

## Installing PKZIP

1. Make a folder for PKZIP, such as `C:\PKZIP`, and copy `pkz204g.exe` into it.
2. In that folder, run `PKZ204G`.
3. Add the folder to the `PATH` line in `AUTOEXEC.BAT`, such as `PATH C:\DOS;C:\PKZIP`, so that TAG's installer and TAG itself find `PKUNZIP.EXE` and `PKZIP.EXE`.
   TAG also runs them, through its `TAGARC.BAT` and `TAGUNARC.BAT`, for QWK mail packets and uploaded zip files.

To unpack a zip file, run `PKUNZIP` with its name, such as `PKUNZIP TAGS27.ZIP`.
The package's MANUAL.DOC describes every option.
