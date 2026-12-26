// Fall back to the on-page walkthrough when the hosted beta ends.
const beta = {
  url: 'https://wetime-1bffe--beta-unpmkyds.web.app/',
  expiresAt: '2027-01-05T13:56:32Z',
};

if (Date.now() < Date.parse(beta.expiresAt)) {
  const link = document.querySelector('[data-beta-link]');
  link.href = beta.url;
  link.querySelector('[data-beta-label]').textContent = 'Try the web beta';
  link.querySelector('[data-beta-arrow]').textContent = '↗';
}

const shareTest = document.querySelector('[data-share-test]');
const statusMessage = document.querySelector('[data-share-status]');
const testUrl = new URL('#android', document.querySelector('link[rel="canonical"]').href).href;
shareTest.hidden = false;
shareTest.addEventListener('click', async () => {
  statusMessage.textContent = '';
  if (navigator.share) {
    try {
      await navigator.share({
        title: 'Test WeTime on Android',
        text: 'Have a U.S. Google Play account? Try WeTime with me for two weeks and see when we’re both free for coffee.',
        url: testUrl,
      });
      return;
    } catch (error) {
      if (error.name === 'AbortError') return;
    }
  }
  try {
    await navigator.clipboard.writeText(testUrl);
    statusMessage.textContent = 'Test link copied. Send it to a friend!';
  } catch {
    statusMessage.textContent = 'Copy this link to invite a friend — ' + testUrl;
  }
});

// Keep the responsive image in place until the first video frame is playing.
function setupHeroVideo() {
  const video = document.querySelector('.hero-video');
  const toggle = document.querySelector('.video-toggle');
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  const connection = navigator.connection;
  if (!('IntersectionObserver' in window) || !video.canPlayType('video/mp4')) return;

  let visible = false;
  let pausedByUser = false;
  let failed = false;

  function showPhoto() {
    video.classList.remove('is-ready');
    toggle.hidden = true;
  }

  function fallback() {
    failed = true;
    video.pause();
    showPhoto();
  }

  function updatePlayback() {
    const saveData = connection?.saveData || ['slow-2g', '2g', '3g'].includes(connection?.effectiveType);
    if (motion.matches || saveData) showPhoto();
    if (failed || motion.matches || saveData || !visible || document.hidden || pausedByUser || video.ended) {
      video.pause();
      return;
    }

    if (!video.src) {
      video.src = video.clientWidth <= 540 ? video.dataset.small : video.dataset.large;
    }
    video.play().catch(error => {
      // Scrolling away can interrupt a pending play request.
      if (error.name !== 'AbortError') fallback();
    });
  }

  video.addEventListener('error', fallback);
  video.addEventListener('playing', () => {
    video.classList.add('is-ready');
    toggle.hidden = false;
    toggle.classList.remove('is-paused');
    toggle.setAttribute('aria-label', 'Pause video');
  });
  video.addEventListener('pause', () => {
    toggle.classList.add('is-paused');
    toggle.setAttribute('aria-label', video.ended ? 'Replay video' : 'Play video');
  });
  toggle.addEventListener('click', () => {
    pausedByUser = !video.paused;
    if (video.ended) video.currentTime = 0;
    updatePlayback();
  });

  document.addEventListener('visibilitychange', updatePlayback);
  motion.addEventListener('change', updatePlayback);
  connection?.addEventListener?.('change', updatePlayback);

  // Let in-page links and quick scrolls pass the banner without fetching video.
  let startTimer;
  new IntersectionObserver(([entry]) => {
    clearTimeout(startTimer);
    if (entry.isIntersecting && !video.src) {
      startTimer = setTimeout(() => {
        visible = true;
        updatePlayback();
      }, 400);
    } else {
      visible = entry.isIntersecting;
      updatePlayback();
    }
  }).observe(video);
}

window.addEventListener('load', setupHeroVideo, { once: true });

async function updateGitHubStars() {
  try {
    const response = await fetch('https://api.github.com/repos/gabecodez/wetime', {
      credentials: 'omit',
      referrerPolicy: 'no-referrer',
    });
    if (!response.ok) return;
    const { stargazers_count: stars } = await response.json();
    if (!Number.isSafeInteger(stars) || stars < 0) return;
    document.querySelector('[data-star-count]').textContent = stars.toLocaleString('en-US');
    document.querySelector('[data-star-label]').textContent = stars === 1 ? 'star' : 'stars';
  } catch {
    // Keep the count in the HTML if GitHub is unreachable.
  }
}

window.addEventListener('load', updateGitHubStars, { once: true });
