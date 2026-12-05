(() => {
  const main = document.querySelector("main");
  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

  if (!main || reduceMotion.matches || !("IntersectionObserver" in window)) return;

  const sections = [...main.querySelectorAll("section, article")];
  if (!sections.length) return;

  sections.forEach((section) => section.classList.add("scroll-reveal"));
  document.documentElement.classList.add("site-scroll-effects");

  const observer = new IntersectionObserver((entries) => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      entry.target.classList.add("is-visible");
      observer.unobserve(entry.target);
    }
  }, {threshold: 0.12, rootMargin: "0px 0px -24px 0px"});

  sections.forEach((section) => observer.observe(section));
})();
