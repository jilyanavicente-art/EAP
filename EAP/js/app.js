/* EAIHS Student Organization Hub - shared JavaScript */
document.addEventListener("DOMContentLoaded", () => {
  // Add a mobile menu button when a navigation bar exists.
  const headerInner = document.querySelector(".header-inner");
  const nav = document.querySelector(".nav");

  if (headerInner && nav) {
    const menuButton = document.createElement("button");
    menuButton.className = "menu-toggle";
    menuButton.type = "button";
    menuButton.setAttribute("aria-expanded", "false");
    menuButton.setAttribute("aria-label", "Toggle navigation");
    menuButton.textContent = "☰ Menu";
    headerInner.insertBefore(menuButton, nav);

    menuButton.addEventListener("click", () => {
      const isOpen = nav.classList.toggle("open");
      menuButton.setAttribute("aria-expanded", String(isOpen));
      menuButton.textContent = isOpen ? "✕ Close" : "☰ Menu";
    });

    // Highlight the current page in the shared navigation.
    const currentFile = window.location.pathname.split("/").pop() || "index.html";
    nav.querySelectorAll("a").forEach(link => {
      const linkFile = link.getAttribute("href").split("/").pop();
      if (linkFile === currentFile) link.classList.add("active");
    });
  }

  // Make detail-page tabs scroll to their corresponding content section.
  const detailTabs = document.querySelectorAll(".detail-tabs a");
  if (detailTabs.length) {
    detailTabs.forEach(tab => {
      tab.addEventListener("click", () => {
        detailTabs.forEach(item => item.classList.remove("active"));
        tab.classList.add("active");
      });
    });

    const sections = [...document.querySelectorAll(".detail-tabs a")]
      .map(link => document.querySelector(link.getAttribute("href")))
      .filter(Boolean);

    if ("IntersectionObserver" in window && sections.length) {
      const observer = new IntersectionObserver(entries => {
        entries.forEach(entry => {
          if (entry.isIntersecting) {
            detailTabs.forEach(tab => {
              tab.classList.toggle(
                "active",
                tab.getAttribute("href") === `#${entry.target.id}`
              );
            });
          }
        });
      }, { rootMargin: "-20% 0px -65% 0px" });

      sections.forEach(section => observer.observe(section));
    }
  }
});
