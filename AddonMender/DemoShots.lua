-- Dev builds only (#@do-not-package@ in the toc, and .pkgmeta ignores it): lets /amend demo shots hide the DEMO
-- markers for the listing screenshots. Players never get a marker-less demo.
local _, ns = ...
ns.ShotsAllowed = true
