document.addEventListener('DOMContentLoaded', () => {
    const menuItems = Array.from(document.querySelectorAll('.menu-item'));
    const tabPanels = Array.from(document.querySelectorAll('.tab-panel'));

    function activateTab(item) {
        menuItems.forEach(mi => {
            mi.classList.remove('active');
            mi.setAttribute('aria-selected', 'false');
        });
        tabPanels.forEach(panel => panel.classList.remove('active'));

        item.classList.add('active');
        item.setAttribute('aria-selected', 'true');
        const targetPanel = document.getElementById(item.getAttribute('data-tab'));
        if (targetPanel) {
            targetPanel.classList.add('active');
        }
    }

    menuItems.forEach((item, idx) => {
        item.addEventListener('click', () => activateTab(item));
        item.addEventListener('keydown', (e) => {
            if (e.key === 'ArrowDown' || e.key === 'ArrowRight') {
                e.preventDefault();
                const next = menuItems[(idx + 1) % menuItems.length];
                next.focus();
                activateTab(next);
            } else if (e.key === 'ArrowUp' || e.key === 'ArrowLeft') {
                e.preventDefault();
                const prev = menuItems[(idx - 1 + menuItems.length) % menuItems.length];
                prev.focus();
                activateTab(prev);
            }
        });
    });

    const brandLogo = document.getElementById('brand-logo');
    if (brandLogo) {
        brandLogo.addEventListener('error', () => { brandLogo.style.display = 'none'; });
    }

    const searchInput = document.getElementById('apps-search');
    if (searchInput) {
        let emptyMsg = document.getElementById('apps-empty');
        if (!emptyMsg) {
            emptyMsg = document.createElement('p');
            emptyMsg.id = 'apps-empty';
            emptyMsg.className = 'subtitle';
            emptyMsg.textContent = 'Aucune application ne correspond à votre recherche.';
            emptyMsg.style.display = 'none';
            const grid = document.querySelector('.apps-grid');
            if (grid && grid.parentNode) grid.parentNode.insertBefore(emptyMsg, grid.nextSibling);
        }
        searchInput.addEventListener('input', () => {
            const q = searchInput.value.trim().toLowerCase();
            let visible = 0;
            document.querySelectorAll('.app-card').forEach(card => {
                const match = card.textContent.toLowerCase().includes(q);
                card.style.display = match ? '' : 'none';
                if (match) visible += 1;
            });
            emptyMsg.style.display = visible === 0 ? '' : 'none';
        });
    }
});

window.__kuilingaApplyState = function (state) {
    if (!state) return;
    const userEl = document.getElementById('user-name');
    if (userEl && state.user) userEl.textContent = state.user;

    const sessionEl = document.getElementById('info-session');
    const badgeEl = document.getElementById('session-badge');
    const heroCard = document.getElementById('install-hero-card');
    if (state.isLive === false) {
        if (sessionEl) sessionEl.textContent = 'Système installé';
        if (badgeEl) badgeEl.textContent = 'Version 1.0';
        if (heroCard) heroCard.style.display = 'none';
    }

    const kbEl = document.getElementById('info-keyboard');
    if (kbEl && state.layout) {
        kbEl.textContent = state.layout === 'us' ? 'Anglais (QWERTY)' : 'Français (AZERTY)';
    }

    if (Array.isArray(state.installedApps)) {
        const installed = new Set(state.installedApps);
        document.querySelectorAll('a[href^="kuilinga://install/"]').forEach(link => {
            const pkg = link.getAttribute('href').replace('kuilinga://install/', '');
            if (installed.has(pkg)) {
                link.textContent = 'Installé';
                link.classList.remove('btn-primary');
                link.classList.add('btn-installed');
                link.setAttribute('aria-disabled', 'true');
                link.style.pointerEvents = 'none';
            }
        });
    }
};
