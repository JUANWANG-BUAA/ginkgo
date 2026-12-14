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

  // 10. One-click copy for macOS terminal quarantine command.
  document.querySelectorAll("[data-copy-text]").forEach((button) => {
    let resetTimer = null;
    button.addEventListener("click", async () => {
      const value = button.getAttribute("data-copy-text") || "";
      if (!value) return;
      let copied = false;
      try {
        if (navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
          await navigator.clipboard.writeText(value);
          copied = true;
        }
      } catch {
        copied = false;
      }
      if (!copied && typeof document.execCommand === "function") {
        try {
          const area = document.createElement("textarea");
          area.value = value;
          area.setAttribute("readonly", "");
          area.className = "sr-only";
          document.body.appendChild(area);
          area.select();
          copied = document.execCommand("copy");
          document.body.removeChild(area);
        } catch {
          copied = false;
        }
      }
      const status = button.closest(".download-note")?.querySelector("[data-copy-status]");
      if (copied) {
        button.textContent = "已复制";
        button.classList.add("is-copied");
        if (status) status.textContent = "已复制终端命令到剪贴板";
      } else {
        button.textContent = "请手动复制";
        if (status) status.textContent = "自动复制不可用，请手动选中命令复制";
      }
      if (resetTimer) clearTimeout(resetTimer);
      resetTimer = setTimeout(() => {
        button.textContent = "复制";
        button.classList.remove("is-copied");
        if (status) status.textContent = "";
      }, 2200);
    });
  });
}

if (
  typeof window !== "undefined" &&
  typeof document !== "undefined" &&
  document.documentElement
) {
  initLandingUI();
}

// Mac, Android and Windows are independent release streams. A newer build on one
// platform must never replace another platform's CTA. Verified static assets
// survive API/network failure.
const releaseRoot = "/JUANWANG-BUAA/ginkgo/releases/";
function trustedReleaseURL(value, prefix) {
  if (typeof value !== "string") return false;
  try {
    const url = new URL(value);
    return (
      url.origin === "https://github.com" &&
      !url.username &&
      !url.password &&
      url.pathname.startsWith(releaseRoot + prefix)
    );
  } catch {
    return false;
  }
}
function releaseAsset(release, suffix, exact = false) {
  return (Array.isArray(release.assets) ? release.assets : []).find(
    (item) =>
      item &&
      typeof item.name === "string" &&
      (exact ? item.name === suffix : item.name.endsWith(suffix)) &&
      item.size > 0 &&
      trustedReleaseURL(item.browser_download_url, "download/"),
  );
}
function androidChecksum(release) {
  const apk = releaseAsset(release, "-android-arm64.apk");
  if (!apk) return undefined;
  return (
    releaseAsset(release, "checksums.txt", true) ||
    releaseAsset(release, apk.name + ".sha256", true)
  );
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
    const releases = (Array.isArray(payload) ? payload : [])
      .filter(
        (item) => item && !item.draft && typeof item.tag_name === "string",
      )
      .sort(
        (a, b) =>
          (Date.parse(b.published_at) || 0) - (Date.parse(a.published_at) || 0),
      );
    const mac = releases.find(
      (item) =>
        (/^(?:desktop|macos)-v\d/.test(item.tag_name) ||
          /^v\d/.test(item.tag_name)) &&
        releaseAsset(item, ".dmg") &&
        trustedReleaseURL(item.html_url, "tag/"),
    );
    const android = releases.find(
      (item) =>
        /^android-v\d/.test(item.tag_name) &&
        releaseAsset(item, "-android-arm64.apk") &&
        androidChecksum(item) &&
        trustedReleaseURL(item.html_url, "tag/android-v"),
    );
    const windows = releases.find(
      (item) =>
        /^(?:desktop|windows)-v\d/.test(item.tag_name) &&
        (releaseAsset(item, "-windows-x64-setup.exe") ||
          releaseAsset(item, "-windows-x64.zip")) &&
        trustedReleaseURL(item.html_url, "tag/"),
    );
    if (mac) {
      const dmg = releaseAsset(mac, ".dmg");
      const dmgUrl = dmg.browser_download_url;
      updateLinks("[data-download-dmg]", dmgUrl);
      updateLinks(
        "[data-download-dmg-proxy]",
        "https://gh-proxy.com/" + dmgUrl,
      );
      updateText("[data-latest-version]", mac.tag_name);
      updateText(
        "[data-macos-version]",
        mac.tag_name.replace(/^(?:desktop|macos)-v|^v/, ""),
      );
      if (trustedReleaseURL(mac.html_url, "tag/"))
        updateLinks("[data-macos-release]", mac.html_url);
      const macZip = releaseAsset(mac, "-macos-universal.zip");
      const sums = releaseAsset(mac, "checksums.txt");
      if (macZip) updateLinks("[data-download-zip]", macZip.browser_download_url);
      if (sums) {
        updateLinks("[data-checksums]", sums.browser_download_url);
        updateLinks("[data-macos-checksums]", sums.browser_download_url);
      }
    }
    if (android) {
      const apk = releaseAsset(
        android,
        "-android-arm64.apk",
      ).browser_download_url;
      updateLinks("[data-download-apk]", apk);
      updateLinks("[data-download-apk-proxy]", "https://gh-proxy.com/" + apk);
      updateText(
        "[data-android-version]",
        android.tag_name.slice("android-v".length),
      );
      const channel = android.tag_name.includes("-beta.")
        ? "Beta"
        : android.tag_name.includes("-alpha.")
          ? "Alpha"
          : "Release";
      updateText("[data-android-channel]", channel);
      if (trustedReleaseURL(android.html_url, "tag/android-v"))
        updateLinks("[data-android-release]", android.html_url);
      const sums = androidChecksum(android);
      if (sums)
        updateLinks("[data-android-checksums]", sums.browser_download_url);
    }
    if (windows) {
      const installer = releaseAsset(windows, "-windows-x64-setup.exe");
      const zip = releaseAsset(windows, "-windows-x64.zip");
      const primary = (installer || zip).browser_download_url;
      updateLinks("[data-download-windows]", primary);
      updateLinks(
        "[data-download-windows-proxy]",
        "https://gh-proxy.com/" + primary,
      );
      if (zip) {
        updateLinks("[data-download-windows-zip]", zip.browser_download_url);
        updateLinks(
          "[data-download-windows-zip-proxy]",
          "https://gh-proxy.com/" + zip.browser_download_url,
        );
      }
      updateText(
        "[data-windows-version]",
        windows.tag_name.replace(/^(?:desktop|windows)-v/, ""),
      );
      if (trustedReleaseURL(windows.html_url, "tag/"))
        updateLinks("[data-windows-release]", windows.html_url);
      const sums = releaseAsset(windows, "checksums.txt");
      if (sums)
        updateLinks("[data-windows-checksums]", sums.browser_download_url);
    }
  } catch {
    // Static, verified download URLs stay available when GitHub cannot be reached.
  } finally {
    clearTimeout(timeout);
  }
}
void updateReleaseLinks();
