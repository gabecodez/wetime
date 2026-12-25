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
