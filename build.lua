-- A tiny, dependency-free static site generator

local function read_file(path)
	local file, err = io.open(path, "r")
	if not file then
		error("Could not read " .. path .. ": " .. err)
	end
	local contents = file:read("*a")
	file:close()

	return contents
end

local function write_file(path, contents)
	local file, err = io.open(path, "w")
	if not file then
		error("Could not write " .. path .. ": " .. err)
	end
	file:write(contents)
	file:close()
end

local function make_directory(path)
	local ok = os.execute('mkdir -p "' .. path .. '"')
	if ok ~= true and ok ~= 0 then
		error("Could not create directory " .. path)
	end
end

local function render(template, values)
	return (
		template:gsub("{{%s*([%w_]+)%s*}}", function(key)
			if values[key] == nil then
				error("Missing template value: " .. key)
			end
			return values[key]
		end)
	)
end

local layout = read_file("src/templates/layout.html")
local header = read_file("src/components/header.html")
local footer = read_file("src/components/footer.html")

local pages = {
	{ path = "index.html", source = "src/pages/home.html" },
	{ path = "blog/index.html", source = "src/pages/blog.html" },
	{ path = "projects/index.html", source = "src/pages/projects.html" },
	{ path = "about/index.html", source = "src/pages/about.html" },
	{ path = "contact/index.html", source = "src/pages/contact.html" },
}

for _, page in ipairs(pages) do
	local content = read_file(page.source)
	local html = render(layout, {
		header = header,
		content = content,
		footer = footer,
	})
	local output_path = "dist/" .. page.path
	local directory = output_path:match("^(.*)/[^/]+$")
	if directory then
		make_directory(directory)
	end
	write_file(output_path, html)
	print("Built " .. output_path)
end

make_directory("dist/assets")
write_file("dist/assets/style.css", read_file("src/assets/style.css"))
