AddonMender.AddFix({
    id = "demo-fix",
    target = "Target",
    title = "Demo fix",
    versions = { "1.*" },
    fits = function() return true end,
    apply = function() return "applied" end,
})
