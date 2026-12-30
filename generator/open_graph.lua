local fs_helpers = require("generator.fs_helpers")
local html = require("generator.html")

local open_graph = {}

local function wrap_words(value, max_length, max_lines)
	local lines = {}
	local line = ""
	local truncated = false
	for word in tostring(value or ""):gmatch("%S+") do
		if line ~= "" and #line + #word + 1 > max_length then
			lines[#lines + 1] = line
			if #lines == max_lines then
				truncated = true
				break
			end
			line = word
		else
			line = line == "" and word or line .. " " .. word
		end
	end
	if line ~= "" and #lines < max_lines then
		lines[#lines + 1] = line
	end
	if truncated and #lines > 0 then
		lines[#lines] = lines[#lines] .. "…"
	end
	return lines
end

local function shell_quote(value)
	return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local converter = "magick"
local magick_available = os.execute("command -v magick >/dev/null 2>&1")
if magick_available ~= true and magick_available ~= 0 then
	converter = "convert"
end

local function add_text(args, text, x, y, size, color, weight, kerning)
	args[#args + 1] = "-font"
	local font_file = weight >= 700 and "Inter-Bold.ttf" or weight >= 600 and "Inter-SemiBold.ttf" or "Inter-Regular.ttf"
	args[#args + 1] = shell_quote("src/assets/fonts/Inter-4.1/extras/ttf/" .. font_file)
	args[#args + 1] = "-weight"
	args[#args + 1] = tostring(weight)
	args[#args + 1] = "-fill"
	args[#args + 1] = shell_quote(color)
	args[#args + 1] = "-pointsize"
	args[#args + 1] = tostring(size)
	args[#args + 1] = "-kerning"
	args[#args + 1] = tostring(kerning)
	args[#args + 1] = "-annotate"
	args[#args + 1] = "+" .. x .. "+" .. y
	args[#args + 1] = shell_quote(text)
end

local function image_slug(slug, title, description)
	local content = "open-graph-layout-2\0" .. slug .. "\0" .. title .. "\0" .. description
	local hash = 5381
	for index = 1, #content do
		hash = (hash * 33 + content:byte(index)) % 2147483647
	end
	return slug .. "-" .. string.format("%08x", hash)
end

function open_graph.generate(slug, title, description)
	local output_directory = "dist/assets/open-graph"
	fs_helpers.make_directory(output_directory)
	local output_name = image_slug(slug, title, description)
	local image_path = output_directory .. "/" .. output_name .. ".jpg"
	local title_lines = wrap_words(title, 26, 2)
	local description_lines = wrap_words(description, 68, 3)
	local title_y = #title_lines > 1 and 274 or 320
	local description_y = title_y + (#title_lines - 1) * 78 + 82
	local args = {
		converter,
		"-size",
		"1200x630",
		shell_quote("xc:#05070a"),
		"-fill",
		shell_quote("#08121b"),
		"-draw",
		shell_quote("polygon 910,0 1200,0 1200,530 910,530"),
		"-stroke",
		shell_quote("#19232e"),
		"-strokewidth",
		"1",
		"-draw",
		shell_quote("line 0,530 1200,530"),
		"-draw",
		shell_quote("line 910,0 910,630"),
		"-stroke",
		"none",
		"-fill",
		shell_quote("#00a5ff"),
		"-draw",
		shell_quote("roundrectangle 72,66 77,100 2,2"),
	}
	add_text(args, "THE INFINITY GLITCH", 96, 91, 18, "#59b9f5", 600, 1)
	for index, line in ipairs(title_lines) do
		add_text(args, line, 72, title_y + (index - 1) * 78, 68, "#e8edf3", 700, -2)
	end
	for index, line in ipairs(description_lines) do
		add_text(args, line, 76, description_y + (index - 1) * 39, 25, "#a6b2bf", 400, 0)
	end
	args[#args + 1] = "-stroke"
	args[#args + 1] = "none"
	args[#args + 1] = "-fill"
	args[#args + 1] = shell_quote("#19232e")
	args[#args + 1] = "-draw"
	args[#args + 1] = shell_quote("rectangle 72,564 1128,565")
	add_text(args, "THEINFINITYGLITCH.DEV", 72, 601, 14, "#758393", 600, 1)
	add_text(args, "CREATING GAMES & SOFTWARE", 850, 601, 14, "#758393", 600, 1)
	args[#args + 1] = "-quality"
	args[#args + 1] = "88"
	args[#args + 1] = shell_quote(image_path)
	local command = table.concat(args, " ")
	local success, _, exit_code = os.execute(command)
	if success ~= true and success ~= 0 then
		error("Could not generate Open Graph image " .. image_path .. " (" .. converter .. " exit " .. tostring(exit_code) .. ")")
	end

	return "/assets/open-graph/" .. output_name .. ".jpg"
end

function open_graph.meta_tags(url, title, description, image)
	local tags = {
		html.tag("meta", { property = "og:type", content = "website" }),
		html.tag("meta", { property = "og:site_name", content = "The Infinity Glitch" }),
		html.tag("meta", { property = "og:title", content = title }),
		html.tag("meta", { property = "og:description", content = description }),
		html.tag("meta", { property = "og:url", content = url }),
		html.tag("meta", { property = "og:image", content = image }),
		html.tag("meta", { property = "og:image:type", content = "image/jpeg" }),
		html.tag("meta", { property = "og:image:width", content = "1200" }),
		html.tag("meta", { property = "og:image:height", content = "630" }),
		html.tag("meta", { property = "og:image:alt", content = title }),
		html.tag("meta", { name = "twitter:card", content = "summary_large_image" }),
		html.tag("meta", { name = "twitter:title", content = title }),
		html.tag("meta", { name = "twitter:description", content = description }),
		html.tag("meta", { name = "twitter:image", content = image }),
	}
	return table.concat(tags, "\n  ")
end

return open_graph
