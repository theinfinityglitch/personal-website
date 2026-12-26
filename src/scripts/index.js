const currentPath = window.location.pathname;

document.querySelectorAll("nav a").forEach((link) => {
  console.log(link);
  const linkPath = new URL(link.href).pathname;

  // Handle both "/" and "/index.html" as the home page
  const isHome =
    (currentPath === "/" || currentPath.endsWith("/index.html")) &&
    (linkPath === "/" || linkPath.endsWith("/index.html"));

  if (isHome || currentPath === linkPath) {
    link.classList.add("active");
    link.setAttribute("aria-current", "page");
  }
});
