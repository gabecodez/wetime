// Fall back to the on-page walkthrough when the hosted beta ends.
const beta = {
  url: 'https://wetime-1bffe--beta-unpmkyds.web.app/',
  expiresAt: '2027-01-05T14:49:32Z',
};

if (Date.now() < Date.parse(beta.expiresAt)) {
  const link = document.querySelector('[data-beta-link]');
  link.href = beta.url;
  link.querySelector('[data-beta-label]').textContent = 'Try the web beta';
  link.querySelector('[data-beta-arrow]').textContent = '↗';
  document.querySelector('[data-beta-secondary]').hidden = false;
}
