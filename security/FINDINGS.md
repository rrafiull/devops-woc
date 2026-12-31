# FileVault security assessment

**Scope:** two local copies of the app with fake storage details. The live site was not scanned.
**Methods:** OWASP ZAP (passive and active scan), `npm audit`, and reading the code.

## Summary

| | Before | After |
| --- | --- | --- |
| ZAP: medium risk | 4 | 1 (accepted) |
| ZAP: low risk | 2 | 0 |
| Vulnerable packages (`npm audit`) | 12, of which 2 critical and 6 high | 0 |
| Found by reading the code | 4 | 1 (reduced: no login) |

## Findings, most serious first

| # | Severity | Finding | Found by | What could happen | Fix | Status |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | High | Stored cross-site scripting: file names were added to the page as HTML | Code review | Someone uploads a file whose name contains code, and it runs in every visitor's browser | Names are now added as plain text, and a content security policy only allows the site's own scripts | Fixed |
| 2 | High | No login | Code review | Anyone who can reach the site can upload and delete files | Limited to approved IP addresses. Adding a login is the proper fix | Reduced |
| 3 | High | 12 vulnerable packages, including `express` and `multer` | `npm audit` | Mostly crashing the app with crafted requests | Updated. The pipeline now blocks packages with critical vulnerabilities | Fixed |
| 4 | Medium | Any file in the storage container could be deleted by its key, even if FileVault didn't list it | Code review | Loss of data belonging to something else | Only files on FileVault's list can be deleted | Fixed |
| 5 | Medium | No upload size limit, and rejected uploads were left on the disk | Code review | Someone fills the disk and stops the app | 10 MB limit, and temporary files are always removed | Fixed |
| 6 | Medium | No content security policy (2 alerts) | ZAP | Nothing to limit the damage from injected code | Policy added | Fixed |
| 7 | Medium | Missing anti-clickjacking header | ZAP | The site could be hidden inside another page to trick people into clicking | The site can no longer be framed | Fixed |
| 8 | Medium | No integrity check on the Google Fonts stylesheet | ZAP | If Google Fonts were compromised, it could change how the page looks | Google changes this file, so a fixed check would break it. The content policy stops it running scripts. Hosting the font ourselves would remove the risk | Accepted |
| 9 | Low | `X-Powered-By` header names the framework | ZAP | Helps an attacker choose an attack | Header removed | Fixed |
| 10 | Low | `X-Content-Type-Options` header missing | ZAP | A browser could treat an upload as a script | Header added | Fixed |

ZAP did not find the most serious problem (1). It explores pages by following links, and file names only appear after JavaScript loads them. Automated scans are a good start, but they don't replace reading the code.

## Access control

| Identity | Can | Can't |
| --- | --- | --- |
| Pipeline | Push images, and update this one web app through a custom role | Read the storage key, open the storage account, see publishing passwords, or reach the cluster |
| Web app | Pull images, and read secrets | Push images, or change secrets |
| Kubernetes cluster | Pull images | Push images |

The pipeline used to have the built-in Website Contributor role, which also allowed stopping and deleting the site. It now has a custom role with four permissions. The **Access check** workflow tests this.

## Next steps

1. Add a login (finding 2)
2. Let the app reach storage with its own identity, so there's no storage key at all
3. Host the font ourselves (finding 8)
