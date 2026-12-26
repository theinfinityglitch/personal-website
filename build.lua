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
	{
		path = "404.html",
		source = "src/pages/404.html",
		title = "Page not found",
		description = "404 - Page not found",
	},
	{ path = "index.html", source = "src/pages/home.html", title = "Home", description = "Creating stuff" },
	{ path = "blog/index.html", source = "src/pages/blog.html", title = "Blog", description = "Where I post stuff" },
	{
		path = "projects/index.html",
		source = "src/pages/projects.html",
		title = "Projects",
		description = "Stuff that I made",
	},
	{ path = "about/index.html", source = "src/pages/about.html", title = "About", description = "About me" },
	{
		path = "contact/index.html",
		source = "src/pages/contact.html",
		title = "Contact",
		description = "Ways to contact me",
	},
}

for _, page in ipairs(pages) do
	local content = read_file(page.source)
	local html = render(layout, {
		title = page.title,
		description = page.description,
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
make_directory("dist/scripts")
write_file("dist/assets/me.jpg", read_file("src/assets/me.jpg"))
write_file("dist/assets/style.css", read_file("src/assets/style.css"))
write_file("dist/scripts/index.js", read_file("src/scripts/index.js"))
