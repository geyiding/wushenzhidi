-- 通用获宝全屏庆祝演出（独立零耦合 UrhoX / Lua 5.4 / NanoVG 模块）
-- 支持 4 阶品级、物品本色放射光束与光晕、OutBack 弹跳升起立绘、扫光、燕尾缎带、5 星评级、粒子/震屏/扩散环、队列连播与快进关闭
-- 建议：仅用于珍品/绝品/稀有奇物或里程碑首获，普通/高频拾取用轻飞入以保留惊喜感
local M = {}
M.__index = M

local min, max, floor, sin, cos, abs, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.abs, math.pi
local rnd = math.random

local TIMING = {
    { intro = 0.45, ready = 0.70 },
    { intro = 0.60, ready = 0.90 },
    { intro = 0.80, ready = 1.20 },
    { intro = 1.35, ready = 1.95 },
}

local TIER_DEF = {
    { name = "凡品", label = "获得物品", rays = 6,  c = { 214, 206, 186 }, glow = { 255, 245, 220 } },
    { name = "良品", label = "获得佳品", rays = 10, c = { 82, 212, 154 },  glow = { 150, 255, 205 } },
    { name = "珍品", label = "珍品现世", rays = 14, c = { 176, 128, 255 }, glow = { 205, 168, 255 } },
    { name = "绝品", label = "绝品现世", rays = 18, c = { 255, 198, 80 },  glow = { 255, 232, 154 } },
}

local INK = { 26, 18, 13 }

-- 可选外部适配钩子：M.Configure({ drawImage=..., drawText=..., measureText=..., fontFace=..., promptBottomOffset=... })
local cfg = {
    drawImage = nil,
    drawText = nil,
    measureText = nil,
    fontFace = nil,
    promptBottomOffset = 88,
}

function M.Configure(opts)
    if type(opts) ~= "table" then return end
    if opts.drawImage ~= nil then cfg.drawImage = opts.drawImage end
    if opts.drawText ~= nil then cfg.drawText = opts.drawText end
    if opts.measureText ~= nil then cfg.measureText = opts.measureText end
    if opts.fontFace ~= nil then cfg.fontFace = opts.fontFace end
    if opts.promptBottomOffset ~= nil then cfg.promptBottomOffset = tonumber(opts.promptBottomOffset) or 88 end
end

local function clamp(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

local function lerp(a, b, u)
    return a + (b - a) * u
end

local function outCubic(u)
    u = 1.0 - clamp(u, 0.0, 1.0)
    return 1.0 - u * u * u
end

local function outBack(u, s)
    s = s or 1.70158
    u = clamp(u, 0.0, 1.0) - 1.0
    return u * u * ((s + 1.0) * u + s) + 1.0
end

local function seg(t, t0, t1)
    return clamp((t - t0) / max(1e-4, t1 - t0), 0.0, 1.0)
end

local function rr(a, b)
    return a + (b - a) * rnd()
end

local function mixRgb(c1, c2, u)
    return {
        lerp(c1[1], c2[1], u),
        lerp(c1[2], c2[2], u),
        lerp(c1[3], c2[3], u),
    }
end

local function rgba(c, a)
    return nvgRGBA(
        floor(clamp(c[1] or 255, 0, 255) + 0.5),
        floor(clamp(c[2] or 255, 0, 255) + 0.5),
        floor(clamp(c[3] or 255, 0, 255) + 0.5),
        floor(clamp(a or 255, 0, 255) + 0.5)
    )
end

local function normalizeRgb(rgb, fallback)
    if type(rgb) ~= "table" or not rgb[1] or not rgb[2] or not rgb[3] then
        return { fallback[1], fallback[2], fallback[3] }
    end
    local r, g, b = tonumber(rgb[1]) or 255, tonumber(rgb[2]) or 255, tonumber(rgb[3]) or 255
    if r <= 1.05 and g <= 1.05 and b <= 1.05 then
        r, g, b = r * 255, g * 255, b * 255
    end
    local out = { clamp(r, 0, 255), clamp(g, 0, 255), clamp(b, 0, 255) }
    local luma = out[1] * 0.299 + out[2] * 0.587 + out[3] * 0.114
    if luma < 80 then
        out = mixRgb(out, { 255, 255, 255 }, 0.18)
    end
    return out
end

-- ---------------------------------------------------------------------------
-- 独立内置图片 / 字体回退适配器（零业务耦合）
-- ---------------------------------------------------------------------------
local imgCache = {}
local uiMod, uiLoaded = nil, false
local imgMod, imgLoaded = nil, false

local function getUI()
    if not uiLoaded then
        uiLoaded = true
        local ok, m = pcall(require, "urhox-libs/UI")
        if ok and type(m) == "table" then uiMod = m end
    end
    return uiMod
end

local function getImageCache()
    if not imgLoaded then
        imgLoaded = true
        local ok, m = pcall(require, "urhox-libs/UI/Core/ImageCache")
        if ok and type(m) == "table" then imgMod = m end
    end
    return imgMod
end

local function getImageHandle(vg, path)
    if not path or path == "" then return 0, 0, 0 end
    local ic = getImageCache()
    if ic and ic.Get then
        local h = floor(tonumber(ic.Get(path)) or 0)
        local iw, ih = 0, 0
        if h > 0 and ic.GetSize then
            local w0, h0 = ic.GetSize(path)
            iw, ih = tonumber(w0) or 0, tonumber(h0) or 0
        end
        if h > 0 then return h, iw, ih end
    end
    local rec = imgCache[path]
    if rec then
        if not rec.ready and rec.handle > 0 and nvgImageSize then
            local ok, iw, ih = pcall(nvgImageSize, vg, rec.handle)
            if ok and iw and iw > 0 and ih and ih > 0 then
                rec.w, rec.h = iw, ih
                if iw > 16 and ih > 16 then rec.ready = true end
            end
        end
        return rec.handle, rec.w, rec.h
    end
    if nvgCreateImage then
        local ok, h = pcall(nvgCreateImage, vg, path, 0)
        if ok and h and h > 0 then
            local iw, ih = 0, 0
            if nvgImageSize then
                local okS, w0, h0 = pcall(nvgImageSize, vg, h)
                if okS and w0 and w0 > 0 then iw, ih = w0, h0 end
            end
            imgCache[path] = { handle = h, w = iw, h = ih, ready = (iw > 16 and ih > 16) }
            return h, iw, ih
        end
    end
    imgCache[path] = { handle = 0, w = 0, h = 0 }
    return 0, 0, 0
end

local function defaultDrawImage(vg, path, cx, cy, boxW, boxH, alpha, tint)
    if cfg.drawImage then
        cfg.drawImage(vg, path, cx, cy, boxW, boxH, alpha, tint)
        return
    end
    local h, iw, ih = getImageHandle(vg, path)
    if not h or h <= 0 or not nvgImagePattern then return end
    local dw, dh = boxW, boxH
    if iw > 0 and ih > 0 then
        local sc = min(boxW / iw, boxH / ih)
        dw, dh = iw * sc, ih * sc
    end
    local dx, dy = cx - dw * 0.5, cy - dh * 0.5
    local pnt
    if tint and nvgImagePatternTinted then
        pnt = nvgImagePatternTinted(vg, dx, dy, dw, dh, 0, h, rgba(tint, floor(255 * (alpha or 1) + 0.5)))
    else
        pnt = nvgImagePattern(vg, dx, dy, dw, dh, 0, h, alpha or 1.0)
    end
    nvgBeginPath(vg)
    nvgRect(vg, dx, dy, dw, dh)
    nvgFillPaint(vg, pnt)
    nvgFill(vg)
end

local function applyFont(vg, family, weight, size)
    local face = cfg.fontFace
    local scaled = size
    local ui = getUI()
    if ui and ui.Theme then
        if not face and ui.Theme.FontFace then
            local ok, f = pcall(ui.Theme.FontFace, family or "sans", weight or "normal")
            if ok and f then face = f end
        end
        if ui.Theme.FontSize then
            local ok, sz = pcall(ui.Theme.FontSize, size)
            if ok and tonumber(sz) then scaled = sz end
        end
    end
    if nvgFontFace then nvgFontFace(vg, face or "sans") end
    if nvgFontSize then nvgFontSize(vg, scaled) end
end

local function defaultMeasureText(vg, s, size, family, weight, spacing)
    if cfg.measureText then
        return cfg.measureText(vg, s, size, family, weight, spacing)
    end
    applyFont(vg, family, weight, size)
    if nvgTextLetterSpacing then nvgTextLetterSpacing(vg, spacing or 0) end
    local adv
    if nvgTextBounds then
        local ok, res = pcall(nvgTextBounds, vg, 0, 0, s)
        if ok and type(res) == "number" and res > 0 then adv = res end
    end
    if nvgTextLetterSpacing and spacing then nvgTextLetterSpacing(vg, 0) end
    if adv then return adv end
    local w = 0
    for _, c in utf8.codes(s or "") do
        w = w + ((c > 255) and size or size * 0.55)
    end
    return w
end

local function defaultDrawText(vg, x, y, s, size, col, family, weight, spacing, alpha255)
    if cfg.drawText then
        cfg.drawText(vg, x, y, s, size, col, family, weight, spacing, alpha255)
        return
    end
    applyFont(vg, family, weight, size)
    if nvgTextAlign and _G.NVG_ALIGN_CENTER and _G.NVG_ALIGN_MIDDLE then
        nvgTextAlign(vg, _G.NVG_ALIGN_CENTER + _G.NVG_ALIGN_MIDDLE)
    end
    if nvgTextLetterSpacing then nvgTextLetterSpacing(vg, spacing or 0) end
    nvgFillColor(vg, rgba(col, alpha255))
    nvgText(vg, x, y, s)
    if nvgTextLetterSpacing and spacing then nvgTextLetterSpacing(vg, 0) end
end

-- ---------------------------------------------------------------------------
-- 轻量粒子 / 震屏 / 扩散环
-- ---------------------------------------------------------------------------
local function newFx()
    return { parts = {}, rings = {}, shakeAmp = 0, shakeT = 0, shakeDur = 0, time = 0 }
end

local function fxAdd(fx, o)
    o.t = 0
    o.life = o.life or 1.0
    o.vx = o.vx or 0
    o.vy = o.vy or 0
    o.g = o.g or 0
    o.drag = o.drag or 0
    o.rot = o.rot or 0
    o.vr = o.vr or 0
    o.size = o.size or 6
    fx.parts[#fx.parts + 1] = o
end

local function fxBurst(fx, x, y, n, base)
    for _ = 1, n do
        local a = rr(base.a0 or 0, base.a1 or PI * 2)
        local sp = rr(base.s0 or 80, base.s1 or 260)
        local o = {}
        for k, v in pairs(base) do o[k] = v end
        o.x = x + rr(-(base.jx or 0), base.jx or 0)
        o.y = y + rr(-(base.jy or 0), base.jy or 0)
        o.vx = cos(a) * sp
        o.vy = sin(a) * sp
        o.life = rr(base.l0 or 0.5, base.l1 or 1.1)
        o.size = rr(base.z0 or 4, base.z1 or 9)
        o.rot = rr(0, 6.28)
        o.vr = rr(-(base.spin or 6), base.spin or 6)
        if base.colors then
            o.color = base.colors[rnd(#base.colors)]
        end
        fxAdd(fx, o)
    end
end

local function fxRing(fx, x, y, r0, r1, color, life, width)
    fx.rings[#fx.rings + 1] = {
        x = x, y = y, r0 = r0, r1 = r1,
        color = color, t = 0, life = life or 0.6, w = width or 8,
    }
end

local function fxShake(fx, amp, dur)
    if amp > fx.shakeAmp then fx.shakeAmp = amp end
    dur = dur or 0.35
    fx.shakeT = max(fx.shakeT, dur)
    fx.shakeDur = max(fx.shakeDur or 0, dur)
end

local function fxShakeOffset(fx)
    if not fx or fx.shakeT <= 0 then return 0, 0 end
    local k = fx.shakeAmp * (fx.shakeT / max(0.01, fx.shakeDur or 0.35))
    return sin(fx.time * 71) * k, cos(fx.time * 59) * k * 0.7
end

local function fxUpdate(fx, dt)
    fx.time = fx.time + dt
    for _, p in ipairs(fx.parts) do
        p.vy = p.vy + p.g * dt
        local k = 1.0 / (1.0 + p.drag * dt)
        p.vx = p.vx * k
        p.vy = p.vy * k
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.rot = p.rot + p.vr * dt
        if p.floor and p.y > p.floor then
            p.y = p.floor
            p.vy = -p.vy * 0.35
            p.vx = p.vx * 0.6
        end
    end
    for i = #fx.parts, 1, -1 do
        local p = fx.parts[i]
        p.t = p.t + dt
        if p.t >= p.life then table.remove(fx.parts, i) end
    end
    for i = #fx.rings, 1, -1 do
        local r = fx.rings[i]
        r.t = r.t + dt
        if r.t >= r.life then table.remove(fx.rings, i) end
    end
    if fx.shakeT > 0 then
        fx.shakeT = fx.shakeT - dt
        if fx.shakeT <= 0 then
            fx.shakeAmp = 0
            fx.shakeDur = 0
        end
    end
end

-- ---------------------------------------------------------------------------
-- 矢量绘图原语
-- ---------------------------------------------------------------------------
local function drawGlow(vg, x, y, r, c, a)
    if r <= 0 or (a or 0) <= 0 then return end
    nvgBeginPath(vg)
    nvgCircle(vg, x, y, r)
    nvgFillPaint(vg, nvgRadialGradient(vg, x, y, 0, r, rgba(c, a), rgba(c, 0)))
    nvgFill(vg)
end

local function drawStar4(vg, x, y, r, c, a, rot)
    nvgSave(vg)
    nvgTranslate(vg, x, y)
    nvgRotate(vg, rot or 0)
    nvgBeginPath(vg)
    nvgMoveTo(vg, 0, -r)
    nvgQuadTo(vg, r * 0.16, -r * 0.16, r, 0)
    nvgQuadTo(vg, r * 0.16, r * 0.16, 0, r)
    nvgQuadTo(vg, -r * 0.16, r * 0.16, -r, 0)
    nvgQuadTo(vg, -r * 0.16, -r * 0.16, 0, -r)
    nvgClosePath(vg)
    nvgFillColor(vg, rgba(c, a))
    nvgFill(vg)
    nvgRestore(vg)
end

local function drawStar5Poly(vg, x, y, r, fill, a)
    nvgBeginPath(vg)
    for i = 0, 9 do
        local ang = -PI * 0.5 + i * PI * 0.2
        local rr0 = (i % 2 == 0) and r or r * 0.45
        local px, py = x + cos(ang) * rr0, y + sin(ang) * rr0
        if i == 0 then nvgMoveTo(vg, px, py) else nvgLineTo(vg, px, py) end
    end
    nvgClosePath(vg)
    nvgFillColor(vg, rgba(fill, a))
    nvgFill(vg)
end

local function drawStar5(vg, x, y, r, fill, a)
    drawStar5Poly(vg, x, y, r + max(1.6, r * 0.16), INK, a)
    drawStar5Poly(vg, x, y, r, fill, a)
end

local function drawRays(vg, cx, cy, r0, r1, count, rot, width, c, a)
    if count <= 0 or a <= 1 then return end
    for i = 0, count - 1 do
        local ang = rot + i * PI * 2 / count
        local w = width
        nvgBeginPath(vg)
        nvgMoveTo(vg, cx + cos(ang - w * 0.3) * r0, cy + sin(ang - w * 0.3) * r0)
        nvgLineTo(vg, cx + cos(ang - w) * r1, cy + sin(ang - w) * r1)
        nvgLineTo(vg, cx + cos(ang + w) * r1, cy + sin(ang + w) * r1)
        nvgLineTo(vg, cx + cos(ang + w * 0.3) * r0, cy + sin(ang + w * 0.3) * r0)
        nvgClosePath(vg)
        nvgFillPaint(vg, nvgRadialGradient(vg, cx, cy, r0, r1, rgba(c, a), rgba(c, 0)))
        nvgFill(vg)
    end
end

local function drawRibbon(vg, rw, rh, col, alphaMul)
    local a = floor(255 * alphaMul + 0.5)
    local hw, hh = rw * 0.5, rh * 0.5
    local pad = 2.6

    -- 纯多边形外描边底，规避 nvgRoundedRect+nvgStroke 告警
    nvgBeginPath(vg)
    nvgMoveTo(vg, -hw - rh * 0.62 - pad, -rh * 0.30 - pad)
    nvgLineTo(vg, -hw, -hh - pad)
    nvgLineTo(vg, hw, -hh - pad)
    nvgLineTo(vg, hw + rh * 0.62 + pad, -rh * 0.30 - pad)
    nvgLineTo(vg, hw + rh * 0.25 + pad * 0.4, 0)
    nvgLineTo(vg, hw + rh * 0.62 + pad, hh + pad)
    nvgLineTo(vg, hw, hh + pad)
    nvgLineTo(vg, -hw, hh + pad)
    nvgLineTo(vg, -hw - rh * 0.62 - pad, hh + pad)
    nvgLineTo(vg, -hw - rh * 0.25 - pad * 0.4, 0)
    nvgClosePath(vg)
    nvgFillColor(vg, rgba(INK, a))
    nvgFill(vg)

    -- 燕尾暗侧
    nvgBeginPath(vg)
    nvgMoveTo(vg, -hw - rh * 0.58, -rh * 0.28)
    nvgLineTo(vg, -hw - rh * 0.24, 0)
    nvgLineTo(vg, -hw - rh * 0.58, hh)
    nvgLineTo(vg, -hw + 2, hh)
    nvgLineTo(vg, -hw + 2, -hh)
    nvgClosePath(vg)
    nvgMoveTo(vg, hw + rh * 0.58, -rh * 0.28)
    nvgLineTo(vg, hw + rh * 0.24, 0)
    nvgLineTo(vg, hw + rh * 0.58, hh)
    nvgLineTo(vg, hw - 2, hh)
    nvgLineTo(vg, hw - 2, -hh)
    nvgClosePath(vg)
    nvgFillColor(vg, rgba(mixRgb(col, { 0, 0, 0 }, 0.46), a))
    nvgFill(vg)

    -- 渐变缎带主体
    local bev = min(5, hh * 0.24)
    nvgBeginPath(vg)
    nvgMoveTo(vg, -hw + bev, -hh)
    nvgLineTo(vg, hw - bev, -hh)
    nvgLineTo(vg, hw, -hh + bev)
    nvgLineTo(vg, hw, hh - bev)
    nvgLineTo(vg, hw - bev, hh)
    nvgLineTo(vg, -hw + bev, hh)
    nvgLineTo(vg, -hw, hh - bev)
    nvgLineTo(vg, -hw, -hh + bev)
    nvgClosePath(vg)
    nvgFillPaint(vg, nvgLinearGradient(vg, 0, -hh, 0, hh,
        rgba(mixRgb(col, { 255, 255, 255 }, 0.26), a),
        rgba(mixRgb(col, { 0, 0, 0 }, 0.28), a)))
    nvgFill(vg)

    -- 上下金边细线
    local gCol = mixRgb(col, { 255, 240, 188 }, 0.65)
    nvgBeginPath(vg)
    nvgRect(vg, -hw + bev + 2, -hh + 1.5, rw - (bev + 2) * 2, 1.4)
    nvgRect(vg, -hw + bev + 2, hh - 2.9, rw - (bev + 2) * 2, 1.4)
    nvgFillColor(vg, rgba(gCol, floor(185 * alphaMul + 0.5)))
    nvgFill(vg)
end

local function fxDraw(vg, fx, alphaMul)
    for _, r in ipairs(fx.rings) do
        local u = outCubic(r.t / r.life)
        local rad = lerp(r.r0, r.r1, u)
        nvgBeginPath(vg)
        nvgCircle(vg, r.x, r.y, rad)
        nvgStrokeColor(vg, rgba(r.color, 225 * (1.0 - r.t / r.life) * alphaMul))
        nvgStrokeWidth(vg, r.w * (1.0 - u * 0.7))
        nvgStroke(vg)
    end

    local function drawPart(p)
        local u = p.t / p.life
        local fade = p.fadeIn and clamp(p.t / p.fadeIn, 0, 1) or 1
        local a = (p.alpha or 255) * fade * (1.0 - u) * alphaMul
        local c = p.color or { 255, 230, 160 }
        local s = p.size * 1.45
        local kind = p.kind or "dot"
        if kind == "star" then
            local tw = 0.6 + 0.4 * sin(p.t * 18 + p.size)
            drawGlow(vg, p.x, p.y, s * 1.8, c, a * 0.45)
            drawStar4(vg, p.x, p.y, s * tw, mixRgb(c, { 255, 255, 255 }, 0.55), a, p.rot * 0.2)
        elseif kind == "confetti" then
            nvgSave(vg)
            nvgTranslate(vg, p.x, p.y)
            nvgRotate(vg, p.rot)
            local ch = s * 0.5 * abs(cos(p.rot * 2)) + 1.5
            nvgBeginPath(vg)
            nvgRect(vg, -s * 0.5, -ch * 0.5, s, ch)
            nvgFillColor(vg, rgba(c, a))
            nvgFill(vg)
            nvgRestore(vg)
        elseif kind == "coin" then
            local wv = abs(cos(p.rot)) * s + s * 0.14
            nvgBeginPath(vg)
            nvgEllipse(vg, p.x, p.y, wv + 1.6, s + 1.6)
            nvgFillColor(vg, rgba({ 110, 66, 16 }, a))
            nvgFill(vg)
            nvgBeginPath(vg)
            nvgEllipse(vg, p.x, p.y, wv, s)
            nvgFillColor(vg, rgba({ 246, 196, 84 }, a))
            nvgFill(vg)
            nvgBeginPath(vg)
            nvgRect(vg, p.x - wv * 0.25, p.y - s * 0.25, wv * 0.5, s * 0.5)
            nvgFillColor(vg, rgba({ 120, 74, 20 }, a * 0.8))
            nvgFill(vg)
        else
            drawGlow(vg, p.x, p.y, s * 2.2, c, a * 0.55)
            nvgBeginPath(vg)
            nvgCircle(vg, p.x, p.y, s * 0.52)
            nvgFillColor(vg, rgba(mixRgb(c, { 255, 255, 255 }, 0.5), a))
            nvgFill(vg)
        end
    end

    if nvgGlobalCompositeOperation and _G.NVG_LIGHTER then
        nvgSave(vg)
        nvgGlobalCompositeOperation(vg, _G.NVG_LIGHTER)
        for _, p in ipairs(fx.parts) do
            if p.add then drawPart(p) end
        end
        nvgRestore(vg)
        for _, p in ipairs(fx.parts) do
            if not p.add then drawPart(p) end
        end
    else
        for _, p in ipairs(fx.parts) do
            drawPart(p)
        end
    end
end

local function outlineText(vg, cx, y, s, maxW, size, col, family, weight, spacing, outlinePx, alpha255)
    if not s or s == "" or alpha255 <= 1 then return end
    local useSize = size
    if maxW and maxW > 0 then
        local mw = defaultMeasureText(vg, s, size, family, weight, spacing)
        if mw > maxW then
            useSize = max(10.0, floor(size * (maxW / mw) * 10) * 0.1)
        end
    end
    local o = outlinePx or max(1.4, useSize * 0.08)
    if o > 0 then
        local oa = floor(alpha255 * 0.92)
        for i = 0, 7 do
            local ang = i * PI * 0.25
            defaultDrawText(vg, cx + cos(ang) * o, y + sin(ang) * o, s, useSize, { 22, 16, 12, 255 }, family, weight, spacing, oa)
        end
    end
    defaultDrawText(vg, cx, y, s, useSize, col, family, weight, spacing, alpha255)
end

-- ---------------------------------------------------------------------------
-- 状态机与外部接口
-- ---------------------------------------------------------------------------
function M.New()
    return setmetatable({
        active = false,
        t = 0,
        tier = 1,
        fx = newFx(),
        spawned = {},
        queue = {},
        dustAcc = 0,
        closing = nil,
        onClose = nil,
    }, M)
end

local function startItem(self, info, onClose)
    self.info = info or {}
    self.onClose = onClose
    self.tier = clamp(floor(tonumber(self.info.tier) or 1), 1, 4)
    local td = TIER_DEF[self.tier]
    self.col = normalizeRgb(self.info.rgb or self.info.color, td.c)
    self.glow = self.info.glow and normalizeRgb(self.info.glow, td.glow) or mixRgb(self.col, { 255, 252, 236 }, 0.38)
    self.active = true
    self.t = 0
    self.fx = newFx()
    self.closing = nil
    self.spawned = {}
    self.dustAcc = 0
end

function M:Play(info, onClose)
    if self.active and not self.closing then
        self.queue[#self.queue + 1] = { info = info, onClose = onClose }
        return
    end
    startItem(self, info, onClose)
end

function M:IsActive()
    return self.active == true
end

function M:Clear()
    self.active = false
    self.closing = nil
    self.info = nil
    self.onClose = nil
    self.queue = {}
    self.spawned = {}
    self.fx = newFx()
end

function M:Tap()
    if not self.active then return true end
    local tm = TIMING[self.tier]
    if self.t < tm.ready then
        self.t = tm.ready
        return false
    end
    if not self.closing then
        self.closing = 0
    end
    return true
end

local function once(self, key, t0, fn)
    if self.t >= t0 and not self.spawned[key] then
        self.spawned[key] = true
        fn()
    end
end

local function spawnTimed(self)
    local tier = self.tier
    local tm = TIMING[tier]
    local col = self.col or TIER_DEF[tier].c
    local glow = self.glow or TIER_DEF[tier].glow

    if self.info.onReveal then
        once(self, "audio", tier == 4 and 0.55 or tm.intro * 0.65, self.info.onReveal)
    end
    if tier == 4 then
        once(self, "boom", 0.55, function()
            fxShake(self.fx, 28, 0.5)
            fxBurst(self.fx, 0, 0, 38, {
                kind = "confetti",
                colors = {
                    col,
                    glow,
                    { 255, 214, 96 },
                    { 255, 246, 224 },
                },
                s0 = 550, s1 = 1350,
                a0 = -PI * 0.95, a1 = -PI * 0.05,
                g = 1300, l0 = 1.5, l1 = 2.4,
                z0 = 11, z1 = 20, spin = 10, drag = 0.8,
            })
            fxBurst(self.fx, 0, 0, 22, {
                kind = "coin",
                s0 = 520, s1 = 1220,
                a0 = -PI * 0.90, a1 = -PI * 0.10,
                g = 2350, l0 = 1.3, l1 = 1.9,
                z0 = 11, z1 = 18, spin = 16, floor = 820,
            })
            fxRing(self.fx, 0, 0, 90, 880, glow, 0.78, 20)
        end)
    elseif tier == 3 then
        once(self, "ring3", tm.intro * 0.65, function()
            fxShake(self.fx, 12, 0.28)
            fxRing(self.fx, 0, 0, 70, 620, glow, 0.58, 12)
        end)
    end

    once(self, "sparkle", tm.intro * 0.80, function()
        fxBurst(self.fx, 0, 0, 8 + tier * 6, {
            kind = "star",
            add = true,
            color = glow,
            s0 = 110, s1 = 220 + tier * 110,
            l0 = 0.60, l1 = 1.20,
            z0 = 8, z1 = 12 + tier * 3,
            drag = 2.0,
        })
    end)

    if tier >= 3 and self.t > tm.intro then
        self.dustAcc = self.dustAcc + 1
        if self.dustAcc % 6 == 0 then
            fxAdd(self.fx, {
                kind = "star",
                add = true,
                color = glow,
                x = (rnd() - 0.5) * 900,
                y = -650,
                vy = 130 + rnd() * 90,
                vx = (rnd() - 0.5) * 40,
                life = 2.8,
                size = 6 + rnd() * 6,
                fadeIn = 0.3,
            })
        end
    end
end

function M:Update(dt)
    if not self.active then return end
    self.t = self.t + dt
    spawnTimed(self)
    fxUpdate(self.fx, dt)
    if self.closing then
        self.closing = self.closing + dt
        if self.closing >= 0.28 then
            local cb = self.onClose
            self.active = false
            self.closing = nil
            self.onClose = nil
            if cb then cb(self.info) end
            if #self.queue > 0 then
                local nxt = table.remove(self.queue, 1)
                startItem(self, nxt.info, nxt.onClose)
            end
        end
    end
end

function M:Draw(vg, x, y, w, h)
    if not self.active then return end
    local info = self.info or {}
    local tier = self.tier
    local t = self.t
    local tm = TIMING[tier]
    local td = TIER_DEF[tier]
    local col = self.col or td.c
    local glow = self.glow or td.glow
    local closeK = self.closing and clamp(1.0 - self.closing / 0.28, 0.0, 1.0) or 1.0
    local unit = min(w, h * 0.60)
    local cx = x + w * 0.5
    local cy = y + h * 0.37

    nvgSave(vg)
    if nvgGlobalAlpha then nvgGlobalAlpha(vg, closeK) end
    local shx, shy = fxShakeOffset(self.fx)
    nvgTranslate(vg, shx * unit / 1000, shy * unit / 1000)

    -- 1. 压暗背景 + 本色径向气氛光晕
    local dim = outCubic(seg(t, 0, 0.30)) * (tier >= 3 and 236 or 222)
    nvgBeginPath(vg)
    nvgRect(vg, x - 40, y - 40, w + 80, h + 80)
    nvgFillColor(vg, rgba({ 6, 7, 11 }, dim))
    nvgFill(vg)

    nvgBeginPath(vg)
    nvgRect(vg, x, y, w, h)
    nvgFillPaint(vg, nvgRadialGradient(vg, cx, cy, unit * 0.08, unit * 0.92,
        rgba(col, 92 * seg(t, 0.08, 0.45) * closeK), rgba(col, 0)))
    nvgFill(vg)

    -- 2. 绝品开场金白全屏闪
    if tier == 4 then
        local fl = seg(t, 0.50, 0.62)
        if fl > 0 and fl < 1 then
            nvgBeginPath(vg)
            nvgRect(vg, x - 40, y - 40, w + 80, h + 80)
            nvgFillColor(vg, rgba(mixRgb(glow, { 255, 250, 232 }, 0.7), 245 * (1.0 - fl) * closeK))
            nvgFill(vg)
        end
    end

    -- 3. 放射光束
    local rayK = outCubic(seg(t, 0.12, tm.intro))
    if rayK > 0.01 then
        if nvgGlobalCompositeOperation and _G.NVG_LIGHTER then
            nvgSave(vg)
            nvgGlobalCompositeOperation(vg, _G.NVG_LIGHTER)
            drawRays(vg, cx, cy, unit * 0.11, unit * (0.58 + 0.52 * rayK), td.rays, t * 0.25, 0.085, glow, (65 + tier * 10) * rayK * closeK)
            if tier >= 4 then
                drawRays(vg, cx, cy, unit * 0.10, unit * 1.18 * rayK, 9, -t * 0.16, 0.05, { 255, 250, 228 }, 72 * rayK * closeK)
            end
            nvgRestore(vg)
        else
            drawRays(vg, cx, cy, unit * 0.11, unit * (0.58 + 0.52 * rayK), td.rays, t * 0.25, 0.085, glow, (55 + tier * 8) * rayK * closeK)
        end
    end
    drawGlow(vg, cx, cy, unit * (0.36 + 0.05 * sin(t * 3.0)), glow, (135 + tier * 10) * seg(t, 0.08, 0.38) * closeK)

    -- 4. 高阶环绕光点
    if tier >= 3 then
        local ok = seg(t, 0.26, tm.intro)
        if ok > 0.01 then
            for i = 0, 11 do
                local a = t * (1.2 + (i % 3) * 0.3) + i * PI / 6
                local rr0 = unit * (0.34 + 0.06 * sin(t * 2.0 + i))
                drawGlow(vg, cx + cos(a) * rr0, cy + sin(a) * rr0 * 0.5, 10, glow, 200 * ok * closeK)
            end
        end
    end

    -- 5. 物件本体：自下而上升起，OutBack 回弹，轻微悬浮 + 底座光影
    local rise = outBack(seg(t, tier == 4 and 0.42 or 0.08, tm.intro), 1.6)
    local size = unit * (0.42 + 0.04 * tier)
    local iy = cy + (1.0 - rise) * h * 0.30 + sin(t * 2.2) * 5
    local sc = 0.60 + 0.40 * rise

    nvgSave(vg)
    nvgTranslate(vg, cx, iy)
    nvgScale(vg, sc, sc)
    nvgBeginPath(vg)
    nvgEllipse(vg, 0, size * 0.52, size * 0.56, size * 0.13)
    nvgFillPaint(vg, nvgRadialGradient(vg, 0, size * 0.52, 2, size * 0.56,
        rgba(glow, 175 * closeK), rgba(glow, 0)))
    nvgFill(vg)
    if info.drawObject then
        info.drawObject(size)
    elseif info.image and info.image ~= "" then
        defaultDrawImage(vg, info.image, 0, 0, size, size, closeK, info.tint)
    end
    nvgRestore(vg)

    -- 6. 表面扫光
    local sweep = seg(t, tm.intro - 0.10, tm.intro + 0.48)
    if sweep > 0 and sweep < 1 then
        if nvgGlobalCompositeOperation and _G.NVG_LIGHTER then
            nvgSave(vg)
            nvgGlobalCompositeOperation(vg, _G.NVG_LIGHTER)
            drawGlow(vg, cx - size * 0.6 + sweep * size * 1.2, iy - size * 0.1, size * 0.22, { 255, 255, 240 }, 115 * sin(sweep * PI) * closeK)
            nvgRestore(vg)
        else
            drawGlow(vg, cx - size * 0.6 + sweep * size * 1.2, iy - size * 0.1, size * 0.22, { 255, 255, 240 }, 85 * sin(sweep * PI) * closeK)
        end
    end

    -- 7. 粒子 + 扩张光环
    nvgSave(vg)
    nvgTranslate(vg, cx, cy)
    nvgScale(vg, unit / 1000, unit / 1000)
    fxDraw(vg, self.fx, closeK)
    nvgRestore(vg)

    -- 8. 燕尾缎带 + 名称 + 星级 + 短注
    local tk = outBack(seg(t, tm.intro * 0.68, tm.intro + 0.24), 2.0)
    local rw = unit * (tier == 4 and 0.86 or 0.70)
    local rh = unit * 0.135
    local promptY = y + h - (cfg.promptBottomOffset or 88)
    local by = min(promptY - rh * 3.45, cy + size * 0.68)
    if tk > 0.01 then
        local titleAlpha = floor(255 * clamp(tk, 0, 1) * closeK + 0.5)
        nvgSave(vg)
        nvgTranslate(vg, cx, by)
        nvgScale(vg, tk, tk)
        drawRibbon(vg, rw, rh, col, closeK)
        outlineText(vg, 0, 0, info.ribbon or td.label, rw - 16, rh * 0.58, { 255, 250, 236, 255 }, "serif", "bold", 1.0, max(1.2, rh * 0.06), titleAlpha)
        nvgRestore(vg)

        local na = seg(t, tm.intro, tm.intro + 0.28)
        local nAlpha = floor(255 * na * closeK + 0.5)
        if nAlpha > 2 then
            local nameRgb = mixRgb(col, { 255, 252, 245 }, 0.65)
            local nameCol = { floor(nameRgb[1] + 0.5), floor(nameRgb[2] + 0.5), floor(nameRgb[3] + 0.5), 255 }
            outlineText(vg, cx, by + rh * 1.25, info.name or "", w - 44, unit * 0.088, nameCol, "serif", "bold", 0.8, max(1.6, unit * 0.008), nAlpha)

            local stars = clamp(floor(tonumber(info.stars) or tier), 1, 5)
            local sr = unit * 0.038
            local starY = by + rh * 2.15
            for i = 1, stars do
                local sk = outBack(seg(t, tm.intro + 0.08 + i * 0.08, tm.intro + 0.26 + i * 0.08), 3.0)
                if sk > 0.01 then
                    nvgSave(vg)
                    nvgTranslate(vg, cx + (i - (stars + 1) * 0.5) * sr * 2.55, starY)
                    nvgScale(vg, sk, sk)
                    drawGlow(vg, 0, 0, sr * 2.1, glow, 92 * na * closeK)
                    drawStar5(vg, 0, 0, sr, { 255, 214, 96 }, 255 * na * closeK)
                    nvgRestore(vg)
                end
            end

            if info.note and info.note ~= "" then
                outlineText(vg, cx, by + rh * 2.96, info.note, w - 48, unit * 0.048, { 226, 216, 196, 255 }, "sans", "normal", 0.4, max(1.0, unit * 0.004), nAlpha)
            end
        end
    end

    -- 9. 脉冲继续提示
    if t >= tm.ready then
        local pulse = (190 + 65 * sin(t * 4.0)) * closeK
        outlineText(vg, cx, promptY, "点击继续", w - 60, max(13.5, unit * 0.045), { 244, 236, 214, 255 }, "serif", "bold", 1.2, 1.6, floor(clamp(pulse, 0, 255) + 0.5))
    end

    nvgRestore(vg)
end

return M
