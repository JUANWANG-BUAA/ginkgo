"use strict";

function initLandingUI() {
  const root = document.documentElement;
  const reducedMotion =
    typeof window.matchMedia === "function" &&
    window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  // 1. Light / Dark theme system with safe storage and hero sync.
  const themeToggle = document.getElementById("theme-toggle");
  const themeColorMeta = document.querySelector('meta[name="theme-color"]');
  let manualHeroPreview = false;

  function readSavedTheme() {
    try {
      const saved = window.localStorage.getItem("ginkgo-theme");
      return saved === "dark" || saved === "light" ? saved : null;
    } catch {
      return null;
    }
  }

  function saveTheme(theme) {
    try {
      window.localStorage.setItem("ginkgo-theme", theme);
    } catch {
      // Ignore storage failures in private browsing or restricted contexts.
    }
  }

  function setHeroPreviewMode(mode, isManual = false) {
    if (isManual) manualHeroPreview = true;
    const targetMode = mode === "dark" ? "dark" : "light";
    const stage = document.querySelector("[data-hero-stage]");
    if (stage) stage.setAttribute("data-hero-stage", targetMode);
    document.querySelectorAll("[data-hero-preview-mode]").forEach((btn) => {
      const active = btn.getAttribute("data-hero-preview-mode") === targetMode;
      btn.classList.toggle("is-active", active);
      btn.setAttribute("aria-pressed", active ? "true" : "false");
    });
    document.querySelectorAll("[data-hero-screen]").forEach((slot) => {
      const active = slot.getAttribute("data-hero-screen") === targetMode;
      slot.classList.toggle("is-active", active);
      slot.hidden = !active;
    });
  }

  function applyTheme(theme) {
    const resolved = theme === "dark" ? "dark" : "light";
    root.setAttribute("data-theme", resolved);
    if (themeColorMeta) {
      themeColorMeta.setAttribute(
        "content",
        resolved === "dark" ? "#0d1410" : "#f1ede4",
      );
    }
    if (themeToggle) {
      const isDark = resolved === "dark";
      themeToggle.setAttribute("aria-pressed", isDark ? "true" : "false");
      themeToggle.setAttribute(
        "aria-label",
        isDark ? "切换到浅色外观" : "切换到深色外观",
      );
    }
    if (!manualHeroPreview) {
      setHeroPreviewMode(resolved, false);
    }
  }

  const colorSchemeMedia =
    typeof window.matchMedia === "function"
      ? window.matchMedia("(prefers-color-scheme: dark)")
      : null;
  const savedTheme = readSavedTheme();
  const initialTheme =
    savedTheme || (colorSchemeMedia && colorSchemeMedia.matches ? "dark" : "light");
  applyTheme(initialTheme);

  if (themeToggle) {
    themeToggle.addEventListener("click", () => {
      const current = root.getAttribute("data-theme") === "dark" ? "dark" : "light";
      const next = current === "dark" ? "light" : "dark";
      saveTheme(next);
      applyTheme(next);
    });
  }

  if (colorSchemeMedia && typeof colorSchemeMedia.addEventListener === "function") {
    colorSchemeMedia.addEventListener("change", (event) => {
      if (!readSavedTheme()) {
        applyTheme(event.matches ? "dark" : "light");
      }
    });
  }

  document.querySelectorAll("[data-hero-preview-mode]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const mode = btn.getAttribute("data-hero-preview-mode");
      setHeroPreviewMode(mode, true);
    });
  });

  // 2. Sticky header elevation on scroll.
  const siteHeader = document.querySelector(".site-header");
  if (siteHeader) {
    const syncHeaderScroll = () => {
      siteHeader.classList.toggle("is-scrolled", window.scrollY > 10);
    };
    syncHeaderScroll();
    window.addEventListener("scroll", syncHeaderScroll, { passive: true });
  }

  // 3. Mobile navigation drawer accessibility.
  const mobileNavigation = document.querySelector(".mobile-nav");
  if (mobileNavigation) {
    mobileNavigation.querySelectorAll("a").forEach((link) => {
      link.addEventListener("click", () => {
        mobileNavigation.open = false;
      });
    });
    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && mobileNavigation.open) {
        mobileNavigation.open = false;
        mobileNavigation.querySelector("summary")?.focus();
      }
    });
  }

  // 4. Active section scroll spy in desktop navigation.
  const navLinks = Array.from(document.querySelectorAll("[data-nav-section]"));
  if (navLinks.length > 0 && typeof IntersectionObserver === "function") {
    const sectionMap = new Map();
    navLinks.forEach((link) => {
      const id = link.getAttribute("data-nav-section");
      const target = id ? document.getElementById(id) : null;
      if (target) sectionMap.set(target, link);
    });
    if (sectionMap.size > 0) {
      const spyObserver = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (!entry.isIntersecting) return;
            const activeLink = sectionMap.get(entry.target);
            if (!activeLink) return;
            navLinks.forEach((item) => {
              item.classList.toggle("is-active", item === activeLink);
            });
          });
        },
        { rootMargin: "-22% 0px -62% 0px", threshold: 0.01 },
      );
      sectionMap.forEach((_, section) => spyObserver.observe(section));
    }
  }

  // 5. Progressive scroll reveal (never hides content without JS or with reduced motion).
  const revealNodes = Array.from(document.querySelectorAll("[data-reveal]"));
  if (
    !reducedMotion &&
    revealNodes.length > 0 &&
    typeof IntersectionObserver === "function"
  ) {
    root.classList.add("has-reveal");
    const revealObserver = new IntersectionObserver(
      (entries, observer) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          entry.target.classList.add("is-visible");
          observer.unobserve(entry.target);
        });
      },
      { rootMargin: "0px 0px -6% 0px", threshold: 0.06 },
    );
    revealNodes.forEach((node) => {
      const rect = node.getBoundingClientRect();
      if (rect.top < window.innerHeight * 0.94) {
        node.classList.add("is-visible");
      } else {
        revealObserver.observe(node);
      }
    });
  }

  // 6. Interactive gallery tabs (desktop / mobile / all).
  const galleryTabs = Array.from(document.querySelectorAll("[data-gallery-tab]"));
  const galleryPanels = Array.from(document.querySelectorAll("[data-gallery-panel]"));

  function selectGalleryTab(filter, moveFocus = false) {
    galleryTabs.forEach((tab) => {
      const active = tab.getAttribute("data-gallery-tab") === filter;
      tab.classList.toggle("is-active", active);
      tab.setAttribute("aria-selected", active ? "true" : "false");
      tab.setAttribute("tabindex", active ? "0" : "-1");
      if (active && moveFocus) tab.focus();
    });
    galleryPanels.forEach((panel) => {
      const kind = panel.getAttribute("data-gallery-panel");
      panel.hidden = filter !== "all" && kind !== filter;
    });
  }

  if (galleryTabs.length > 0 && galleryPanels.length > 0) {
    selectGalleryTab("desktop", false);
    galleryTabs.forEach((tab, index) => {
      tab.addEventListener("click", () => {
        const filter = tab.getAttribute("data-gallery-tab") || "desktop";
        selectGalleryTab(filter, false);
      });
      tab.addEventListener("keydown", (event) => {
        let nextIndex = -1;
        if (event.key === "ArrowRight") {
          nextIndex = (index + 1) % galleryTabs.length;
        } else if (event.key === "ArrowLeft") {
          nextIndex = (index - 1 + galleryTabs.length) % galleryTabs.length;
        } else if (event.key === "Home") {
          nextIndex = 0;
        } else if (event.key === "End") {
          nextIndex = galleryTabs.length - 1;
        }
        if (nextIndex >= 0) {
          event.preventDefault();
          const filter =
            galleryTabs[nextIndex].getAttribute("data-gallery-tab") || "desktop";
          selectGalleryTab(filter, true);
        }
      });
    });
  }

  // 7. Interactive desktop featured screenshot switcher.
  const desktopSlides = Array.from(document.querySelectorAll("[data-desktop-slide]"));
  const desktopThumbs = Array.from(document.querySelectorAll("[data-desktop-thumb]"));
  const featuredTitle = document.querySelector("[data-featured-title]");
  const featuredDesc = document.querySelector("[data-featured-desc]");
  const featuredZoomBtn = document.querySelector("[data-featured-zoom]");
  let activeDesktopSlide = "0";

  function selectDesktopSlide(indexStr) {
    activeDesktopSlide = indexStr;
    desktopSlides.forEach((slide) => {
      const active = slide.getAttribute("data-desktop-slide") === indexStr;
      slide.classList.toggle("is-active", active);
      slide.hidden = !active;
    });
    desktopThumbs.forEach((thumb) => {
      const active = thumb.getAttribute("data-desktop-thumb") === indexStr;
      thumb.classList.toggle("is-active", active);
      thumb.setAttribute("aria-pressed", active ? "true" : "false");
      if (active) {
        const title = thumb.getAttribute("data-slide-title");
        const desc = thumb.getAttribute("data-slide-desc");
        if (featuredTitle && title) featuredTitle.textContent = title;
        if (featuredDesc && desc) featuredDesc.textContent = desc;
      }
    });
  }

  desktopThumbs.forEach((thumb) => {
    thumb.addEventListener("click", () => {
      const idx = thumb.getAttribute("data-desktop-thumb") || "0";
      selectDesktopSlide(idx);
    });
  });

  // 8. Upgraded Lightbox with previous/next navigation and counter.
  const preview = document.getElementById("lightbox");
  const previewImage = preview?.querySelector("img");
  const previewTitle = document.getElementById("preview-title");
  const previewCounter = document.getElementById("preview-counter");
  const previewPrev = document.getElementById("preview-prev");
  const previewNext = document.getElementById("preview-next");
  let previewTrigger = null;
  let galleryItems = [];
  let currentPreviewIndex = 0;

  if (preview && previewImage && typeof preview.showModal === "function") {
    const seenHref = new Set();
    const preferredOrder = [
      ...document.querySelectorAll("#screenshots [data-preview]"),
      ...document.querySelectorAll("[data-preview]"),
    ];
    preferredOrder.forEach((link) => {
      const href = link.getAttribute("href");
      const img = link.querySelector("img");
      if (!href || !img || seenHref.has(href)) return;
      seenHref.add(href);
      galleryItems.push({
        href,
        src: img.getAttribute("src") || href,
        alt: img.getAttribute("alt") || "应用截图",
      });
    });

    function renderLightboxIndex(index) {
      if (galleryItems.length === 0) return;
      currentPreviewIndex =
        ((index % galleryItems.length) + galleryItems.length) % galleryItems.length;
      const item = galleryItems[currentPreviewIndex];
      previewImage.setAttribute("src", item.href);
      previewImage.setAttribute("alt", item.alt);
      if (previewTitle) previewTitle.textContent = item.alt;
      if (previewCounter) {
        previewCounter.textContent =
          String(currentPreviewIndex + 1) + " / " + String(galleryItems.length);
      }
    }

    function openLightboxForHref(href, triggerEl) {
      const index = galleryItems.findIndex((item) => item.href === href);
      if (index < 0) return false;
      previewTrigger = triggerEl || null;
      renderLightboxIndex(index);
      preview.showModal();
      return true;
    }

    document.querySelectorAll("[data-preview]").forEach((link) => {
      link.addEventListener("click", (event) => {
        if (
          event.button !== 0 ||
          event.ctrlKey ||
          event.metaKey ||
          event.shiftKey ||
          event.altKey
        ) {
          return;
        }
        const href = link.getAttribute("href");
        if (!href) return;
        if (openLightboxForHref(href, link)) {
          event.preventDefault();
        }
      });
    });

    if (featuredZoomBtn) {
      featuredZoomBtn.addEventListener("click", () => {
        const activeSlide = desktopSlides.find(
          (slide) => slide.getAttribute("data-desktop-slide") === activeDesktopSlide,
        );
        const href = activeSlide?.getAttribute("href");
        if (href) openLightboxForHref(href, featuredZoomBtn);
      });
    }

    if (previewPrev) {
      previewPrev.addEventListener("click", () => {
        renderLightboxIndex(currentPreviewIndex - 1);
      });
    }
    if (previewNext) {
      previewNext.addEventListener("click", () => {
        renderLightboxIndex(currentPreviewIndex + 1);
      });
    }

    preview.addEventListener("keydown", (event) => {
      if (!preview.open) return;
      if (event.key === "ArrowLeft") {
        event.preventDefault();
        renderLightboxIndex(currentPreviewIndex - 1);
      } else if (event.key === "ArrowRight") {
        event.preventDefault();
        renderLightboxIndex(currentPreviewIndex + 1);
      }
    });

    preview.addEventListener("click", (event) => {
      if (event.target === preview) {
        const bounds = preview.getBoundingClientRect();
        if (
          event.clientX < bounds.left ||
          event.clientX > bounds.right ||
          event.clientY < bounds.top ||
          event.clientY > bounds.bottom
        ) {
          preview.close();
        }
      }
    });

    preview.addEventListener("close", () => {
      previewTrigger?.focus();
    });
  }

  // 9. Smart OS detection for highlighting matching platform card.
  function detectPlatform() {
    const uaDataPlatform =
      typeof navigator !== "undefined" &&
      navigator.userAgentData &&
      typeof navigator.userAgentData.platform === "string"
        ? navigator.userAgentData.platform.toLowerCase()
        : "";
    const ua =
      typeof navigator !== "undefined" && typeof navigator.userAgent === "string"
        ? navigator.userAgent.toLowerCase()
        : "";
    if (uaDataPlatform.includes("android") || ua.includes("android")) {
      return "android";
    }
    if (uaDataPlatform.includes("win") || ua.includes("windows")) {
      return "windows";
    }
    if (
      uaDataPlatform.includes("mac") ||
      (ua.includes("macintosh") && !ua.includes("iphone") && !ua.includes("ipad"))
    ) {
      return "macos";
    }
    return null;
  }

  const detectedPlatform = detectPlatform();
  if (detectedPlatform) {
    const matchedCard = document.querySelector(
      '[data-platform="' + detectedPlatform + '"]',
    );
    if (matchedCard) {
      matchedCard.classList.add("is-recommended");
      const badge = matchedCard.querySelector("[data-recommended-badge]");
      if (badge) badge.hidden = false;
    }
    const heroCtaLabel = document.querySelector("[data-hero-cta-label]");
    const labelMap = {
      macos: "下载 macOS 公开试用版",
      windows: "下载 Windows 公开试用版",
      android: "下载 Android 公开试用版",
    };
    if (heroCtaLabel && labelMap[detectedPlatform]) {
      heroCtaLabel.textContent = labelMap[detectedPlatform];
    }
  }
}

if (
  typeof window !== "undefined" &&
  typeof document !== "undefined" &&
  document.documentElement
) {
  initLandingUI();
}

// Android and Desktop publish separately. Only switch a complete set of links.
const releaseRoot = "https://github.com/JUANWANG-BUAA/ginkgo/releases/";
function assetURL(release, name) {
  const url = releaseRoot + "download/" + release.tag_name + "/" + name;
  return Array.isArray(release.assets) && release.assets.some(
    (asset) => asset?.name === name && asset.size > 0 && asset.browser_download_url === url,
  ) ? url : null;
}
function releaseLinks(release) {
  const tag = release?.tag_name;
  if (release?.draft || typeof tag !== "string" ||
      release.html_url !== releaseRoot + "tag/" + tag) return null;
  const match = /^(android|desktop)-v(\d+\.\d+\.\d+(?:-(?:alpha|beta|rc)\.\d+)?)$/.exec(tag);
  if (!match) return null;
  const [, platform, version] = match;
  const file = (suffix) => assetURL(release, "Ginkgo-" + version + suffix);
  const common = { platform, version, url: release.html_url };
  const sums = assetURL(release, "checksums.txt");
  if (platform === "android") {
    const apk = file("-android-arm64.apk");
    const checksum = file("-android-arm64.apk.sha256") || sums;
    return apk && checksum ? { ...common, apk, checksum } : null;
  }
  const dmg = file("-macos-universal.dmg");
  const installer = file("-windows-x64-setup.exe");
  const zip = file("-windows-x64.zip");
  return dmg && installer && zip && sums
    ? { ...common, dmg, installer, zip, checksum: sums }
    : null;
}
function updateLinks(selector, value) {
  document.querySelectorAll(selector).forEach((link) => {
    link.href = value;
  });
}
function updateText(selector, value) {
  document.querySelectorAll(selector).forEach((element) => {
    element.textContent = value;
  });
}
async function updateReleaseLinks() {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 8000);
  try {
    const response = await fetch(
      "https://api.github.com/repos/JUANWANG-BUAA/ginkgo/releases?per_page=100",
      {
        headers: { Accept: "application/vnd.github+json" },
        signal: controller.signal,
      },
    );
    if (!response.ok) return;
    const payload = await response.json();
    if (!Array.isArray(payload)) return;
    const releases = payload
      .filter(Boolean)
      .sort((a, b) => (Date.parse(b.published_at) || 0) - (Date.parse(a.published_at) || 0))
      .map(releaseLinks);
    const android = releases.find((item) => item?.platform === "android");
    const desktop = releases.find((item) => item?.platform === "desktop");
    function setDownload(key, url) {
      updateLinks("[data-download-" + key + "]", url);
      updateLinks("[data-download-" + key + "-proxy]", "https://gh-proxy.com/" + url);
    }
    function setRelease(key, release) {
      updateText("[data-" + key + "-version]", release.version);
      updateLinks("[data-" + key + "-release]", release.url);
      updateLinks("[data-" + key + "-checksums]", release.checksum);
    }
    if (android) {
      setRelease("android", android);
      setDownload("apk", android.apk);
      const channel = android.version.includes("-beta.") ? "Beta"
        : android.version.includes("-alpha.") ? "Alpha" : "Release";
      updateText("[data-android-channel]", channel);
    }
    if (desktop) {
      setRelease("macos", desktop);
      setRelease("windows", desktop);
      setDownload("dmg", desktop.dmg);
      setDownload("windows", desktop.installer);
      updateLinks("[data-download-windows-zip]", desktop.zip);
    }
  } catch {
    // Static, verified download URLs stay available when GitHub cannot be reached.
  } finally {
    clearTimeout(timeout);
  }
}
void updateReleaseLinks();
