const currentPath = window.location.pathname;
document.body.classList.add("has-js");

document.querySelectorAll("nav a").forEach((link) => {
  const linkPath = new URL(link.href).pathname;

  // Handle both "/" and "/index.html" as the home page
  const isHome =
    (currentPath === "/" || currentPath.endsWith("/index.html")) &&
    (linkPath === "/" || linkPath.endsWith("/index.html"));
  const isSection = linkPath !== "/" && currentPath.startsWith(linkPath);

  if (isHome || currentPath === linkPath || isSection) {
    link.classList.add("active");
    link.setAttribute("aria-current", "page");
  }
});

const navToggle = document.querySelector(".nav-toggle");
const mainNav = document.querySelector(".main-nav");

if (navToggle && mainNav) {
  const closeMenu = () => {
    navToggle.setAttribute("aria-expanded", "false");
    navToggle.setAttribute("aria-label", "Open navigation menu");
    mainNav.classList.remove("is-open");
  };

  navToggle.addEventListener("click", () => {
    const isOpen = navToggle.getAttribute("aria-expanded") === "true";
    navToggle.setAttribute("aria-expanded", String(!isOpen));
    navToggle.setAttribute(
      "aria-label",
      isOpen ? "Open navigation menu" : "Close navigation menu",
    );
    mainNav.classList.toggle("is-open", !isOpen);
  });

  mainNav.addEventListener("click", (event) => {
    if (event.target.closest("a")) closeMenu();
  });

  document.addEventListener("keydown", (event) => {
    if (
      event.key === "Escape" &&
      navToggle.getAttribute("aria-expanded") === "true"
    ) {
      closeMenu();
      navToggle.focus();
    }
  });

  window
    .matchMedia("(min-width: 761px)")
    .addEventListener("change", (event) => {
      if (event.matches) closeMenu();
    });
}
