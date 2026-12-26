-- Run from the library root with lua scripts/test_color_preview.lua
local file = assert(io.open("runtime/LibSettingsDesigner/LibSettingsDesignerUI.lua"))
local source = file:read("*a")
file:close()
local helper = assert(source:match("(function lib%._Internal%.setSwatchColor.-)function lib%.ApplyShapeColorTexture"))
local lib = { _Internal = {} }
assert((loadstring or load)("local lib = ...\n" .. helper))(lib)

for _, size in ipairs({ {34, 24}, {24, 20} }) do
	local swatch = { Texture = {}, layers = {} }
	function swatch.Texture:SetColorTexture(_, _, _, alpha) self.alpha = alpha end
	function swatch:GetWidth() return size[1] end
	function swatch:GetHeight() return size[2] end
	function swatch:CreateTexture(_, layer, _, level)
		assert(layer == "OVERLAY" and level < 0)
		local t = {}
		function t:SetShown(show) self.shown = show end
		function t:SetAllPoints(target) assert(target == swatch.Texture) end
		function t:SetSize(w, h) assert(w > 0 and h > 0) end
		function t:SetPoint() end
		function t:SetColorTexture(gray) self.gray = gray end
		table.insert(self.layers, t)
		return t
	end
	local apply = lib._Internal.setSwatchColor
	apply(swatch, 0, 0, 0)
	assert(#swatch.layers == 0 and swatch.Texture.alpha == 1)
	for _, alpha in ipairs({0, 0.5, 1, 0, 1}) do
		apply(swatch, 0, 0, 0, alpha)
		assert(swatch.Texture.alpha == alpha)
		assert(#swatch.layers == 5 and swatch.layers[1].gray ~= swatch.layers[2].gray)
		for _, t in ipairs(swatch.layers) do assert(t.shown == (alpha < 1)) end
	end
end
print("PASS transparent black, partial opacity and opaque swatch reuse")
