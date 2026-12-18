/* =========================================================
   VECHECODEX.DAO.ETH — Shared Application JavaScript
   Зависит от ethers v6 (подключается на странице через CDN).
   ========================================================= */

window.APP = (function () {
  'use strict';

  // ---------------- Configuration ----------------
  const CONFIG = {
    chainId:       42161,          // Arbitrum One
    chainIdHex:    '0xa4b1',
    testChainId:   421614,         // Arbitrum Sepolia
    testChainIdHex:'0x66eee',
    explorer:      'https://arbiscan.io',
    testExplorer:  'https://sepolia.arbiscan.io',
    // ⚠️ Замените нули на реальные адреса после деплоя
    contracts: {
      vecheToken:   '0x5FbDB2315678afecb367f032d93F642f64180aa3',
      votingPlugin: '0x0000000000000000000000000000000000000000',
      pluginRepo:   '0x0000000000000000000000000000000000000000',
      dao:          '0x0000000000000000000000000000000000000000',
      treasury:     '0x0000000000000000000000000000000000000000',
    },
  };

  // ---------------- Minimal ABIs ----------------
  const ABIS = {
    vecheToken: [
      'function isMember(address account) view returns (bool)',
      'function balanceOf(address owner) view returns (uint256)',
      'function totalSupply() view returns (uint256)',
      'function tokenOfOwnerByIndex(address owner, uint256 index) view returns (uint256)',
      'function delegates(address) view returns (address)',
      'function delegate(address to)',
      'function revokeDelegation()',
      'event MemberRegistered(address indexed member, uint256 tokenId)',
    ],
    votingPlugin: [
      'function proposalCount() view returns (uint256)',
      'function vote(uint256 proposalId, uint8 support)',
      'function createProposal(bytes metadata, bytes actions, uint256 allowFailureMap, uint64 startDate, uint64 endDate) returns (uint256)',
      'function executeProposal(uint256 proposalId)',
      'function penalizeNonVoters(uint256 proposalId)',
      'function depositStake() payable',
      'function withdrawStake(uint256 amount)',
      'function stakes(address) view returns (uint256)',
      'event Voted(uint256 indexed proposalId, address indexed voter, uint8 support)',
    ],
  };

  // ---------------- State ----------------
  const state = {
    provider: null,
    signer: null,
    account: null,
    chainId: null,
  };

  // ---------------- Utilities ----------------
  const shortAddr = (addr, head = 6, tail = 4) => {
    if (!addr) return '—';
    return addr.slice(0, head) + '…' + addr.slice(-tail);
  };

  const isZeroAddress = (addr) => !addr || /^0x0{40}$/i.test(addr);

  const isDeployed = (name) => !isZeroAddress(CONFIG.contracts[name]);

  const formatETH = (wei, decimals = 4) => {
    if (wei == null) return '—';
    const eth = Number(wei) / 1e18;
    if (eth === 0) return '0 ETH';
    if (eth < 0.0001) return '<0.0001 ETH';
    return eth.toFixed(decimals).replace(/\.?0+$/, '') + ' ETH';
  };

  const formatNumber = (n) => new Intl.NumberFormat('ru-RU').format(n);

  const toast = (message, type = 'info', duration = 4000) => {
    const el = document.createElement('div');
    el.className = `toast toast-${type}`;
    el.textContent = message;
    document.body.appendChild(el);
    requestAnimationFrame(() => el.classList.add('toast-show'));
    setTimeout(() => {
      el.classList.remove('toast-show');
      setTimeout(() => el.remove(), 300);
    }, duration);
  };

  // ---------------- Wallet ----------------
  async function connectWallet() {
    if (typeof window.ethereum === 'undefined') {
      toast('Установите MetaMask: https://metamask.io', 'error');
      return null;
    }
    if (typeof ethers === 'undefined') {
      toast('Не загружена библиотека ethers.js. Проверьте интернет.', 'error');
      return null;
    }
    try {
      const accounts = await window.ethereum.request({ method: 'eth_requestAccounts' });
      state.account = accounts[0];
      try { localStorage.setItem('wallet', state.account); } catch (_) {}

      state.provider = new ethers.BrowserProvider(window.ethereum);
      state.signer   = await state.provider.getSigner();
      state.chainId  = Number((await state.provider.getNetwork()).chainId);

      window.ethereum.on?.('accountsChanged', (accs) => {
        state.account = accs[0] || null;
        try {
          if (state.account) localStorage.setItem('wallet', state.account);
          else localStorage.removeItem('wallet');
        } catch (_) {}
        paintHeaderWallet();
        window.dispatchEvent(new CustomEvent('wallet:accountsChanged', { detail: state }));
      });

      window.ethereum.on?.('chainChanged', () => window.location.reload());

      toast(`Подключено: ${shortAddr(state.account)}`, 'success');
      window.dispatchEvent(new CustomEvent('wallet:connected', { detail: state }));
      return state;
    } catch (err) {
      console.error(err);
      toast('Ошибка подключения: ' + (err.message || err), 'error');
      return null;
    }
  }

  async function ensureNetwork(testnet = false) {
    if (!window.ethereum) return false;
    const targetHex = testnet ? CONFIG.testChainIdHex : CONFIG.chainIdHex;
    const current = await window.ethereum.request({ method: 'eth_chainId' });
    if (current === targetHex) return true;
    try {
      await window.ethereum.request({
        method: 'wallet_switchEthereumChain',
        params: [{ chainId: targetHex }],
      });
      return true;
    } catch (err) {
      if (err.code === 4902) {
        toast('Сеть не добавлена в MetaMask. Добавьте вручную.', 'warning');
      }
      return false;
    }
  }

  // ---------------- Contract reads ----------------
  async function readContract(name, method, args = []) {
    if (!state.provider || !isDeployed(name)) return null;
    try {
      const c = new ethers.Contract(CONFIG.contracts[name], ABIS[name], state.provider);
      return await c[method](...args);
    } catch (err) {
      console.error(`readContract ${name}.${method}:`, err);
      return null;
    }
  }

  async function writeContract(name, method, args = [], value = 0n) {
    if (!state.signer) {
      toast('Подключите кошелёк', 'warning');
      return null;
    }
    if (!isDeployed(name)) {
      toast('Контракт ещё не развёрнут', 'warning');
      return null;
    }
    try {
      const c = new ethers.Contract(CONFIG.contracts[name], ABIS[name], state.signer);
      const tx = value > 0n
        ? await c[method](...args, { value })
        : await c[method](...args);
      toast('Транзакция отправлена…', 'info');
      const receipt = await tx.wait();
      toast('Транзакция подтверждена ✓', 'success');
      return receipt;
    } catch (err) {
      console.error(`writeContract ${name}.${method}:`, err);
      toast('Ошибка: ' + (err.shortMessage || err.message || 'неизвестно'), 'error');
      return null;
    }
  }

  // ---------------- UI helpers ----------------
  function paintHeaderWallet() {
    const btn = document.getElementById('connect-btn');
    if (!btn) return;
    if (state.account) {
      btn.textContent = shortAddr(state.account);
      btn.classList.add('btn-connected');
    } else {
      btn.textContent = 'Подключить кошелёк';
      btn.classList.remove('btn-connected');
    }
  }

  function markActiveNav() {
    const path = location.pathname.split('/').pop() || 'index.html';
    document.querySelectorAll('nav a').forEach((a) => {
      if (a.getAttribute('href') === path) a.classList.add('active');
    });
  }

  function restoreSession() {
    let saved = null;
    try { saved = localStorage.getItem('wallet'); } catch (_) {}
    if (saved && window.ethereum) {
      state.account = saved;
      if (typeof ethers !== 'undefined') {
        state.provider = new ethers.BrowserProvider(window.ethereum);
      }
      window.dispatchEvent(new CustomEvent('wallet:restored', { detail: state }));
    }
  }

  // ---------------- Init ----------------
  function init() {
    markActiveNav();

    const btn = document.getElementById('connect-btn');
    if (btn) btn.addEventListener('click', connectWallet);

    window.addEventListener('wallet:connected', paintHeaderWallet);
    window.addEventListener('wallet:restored', paintHeaderWallet);
    window.addEventListener('wallet:accountsChanged', paintHeaderWallet);

    restoreSession();
    paintHeaderWallet();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }

  return {
    config: CONFIG,
    abis: ABIS,
    state,
    connectWallet,
    ensureNetwork,
    readContract,
    writeContract,
    isDeployed,
    isZeroAddress,
    shortAddr,
    formatETH,
    formatNumber,
    toast,
  };
})();