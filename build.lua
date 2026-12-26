-- A tiny, dependency-free static site generator

local fs_helpers = require("generator.fs_helpers")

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

local layout = fs_helpers.read_file("src/templates/layout.html")
local header = fs_helpers.read_file("src/components/header.html")
local footer = fs_helpers.read_file("src/components/footer.html")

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
	local content = fs_helpers.read_file(page.source)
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
		fs_helpers.make_directory(directory)
	end
	fs_helpers.write_file(output_path, html)
	print("Built " .. output_path)
end

fs_helpers.make_directory("dist/assets")
fs_helpers.make_directory("dist/scripts")
fs_helpers.write_file("dist/assets/me.jpg", fs_helpers.read_file("src/assets/me.jpg"))
fs_helpers.write_file("dist/assets/style.css", fs_helpers.read_file("src/assets/style.css"))
fs_helpers.write_file("dist/scripts/index.js", fs_helpers.read_file("src/scripts/index.js"))
