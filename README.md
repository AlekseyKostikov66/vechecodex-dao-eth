# VECHECODEX DAO ETH

> Децентрализованная автономная организация с непередаваемым токеном управления **VECHE**, построенная на **Aragon OSx** и развёрнутая на **Arbitrum One**.

---

## 📑 Содержание

- [Концепция](#-концепция)
- [Токены](#-токены)
- [Свойства токена VECHE](#-свойства-токена-veche)
- [Incentivized Voting Plugin](#-incentivized-voting-plugin)
- [Структура проекта](#-структура-проекта)
- [Технологический стек](#-технологический-стек)
- [Конфигурация Hardhat](#-конфигурация-hardhat)
- [Быстрый старт](#-быстрый-старт)
- [Развёртывание](#-развёртывание)
- [Домен VECHECODEX](#-домен-vechecodex)
- [Манифест и авторство](#-манифест-и-авторство)
- [Безопасность](#-безопасность)
- [Адреса контрактов](#-адреса-контрактов)
- [Дорожная карта](#-дорожная-карта)
- [Лицензии](#-лицензии)
- [Вклад](#-вклад)
- [Контакты и ресурсы](#-контакты-и-ресурсы)

---

## 🏛️ Концепция

**VECHECODEX DAO** — это цифровая транснациональная парламентская республика и всепланетарное законодательное собрание, где право голоса является неотчуждаемым правом каждого совершеннолетнего и дееспособного человека.

---

## 🪙 Токены

| Актив | Тип | Назначение | Можно продать? |
| --- | --- | --- | --- |
| **VECHE** | ERC-721 (Soulbound / ERC-6884) | Право голоса в управлении DAO | ❌ Нет |
| **ETH** | Нативная криптовалюта | Казна DAO, инвестиции, гранты | ✅ Да (нативно) |

---

## 🔑 Свойства токена VECHE

- ✅ **Непродаваемый** — нельзя передать, продать или обменять
- ✅ **Несгораемый** — владелец не может уничтожить свой голос
- ✅ **Ненаследуемый** — привязан к конкретному адресу
- ✅ **Делегируемый** — право голоса можно передать доверенному лицу
- ✅ **Мгновенно отзываемый** — делегирование можно отозвать в любой момент

---

## 🗳️ Incentivized Voting Plugin

Ключевой компонент проекта — кастомный плагин голосования **IncentivizedVecheVotingPlugin**, реализующий экономическую модель участия.

### Механика стимулирования

| Параметр | Значение | Описание |
| --- | --- | --- |
| Награда за создание предложения | `0.0005 ETH` | Выплачивается автору при исполнении |
| Награда за голосование | `0.0001 ETH` | Выплачивается каждому голосующему |
| Штраф за неучастие | `0.0005 ETH` | Снимается с залога не голосовавших |
| Минимальный залог | `0.01 ETH` | Блокируется на время голосования |

### Параметры голосования

| Параметр | Значение |
| --- | --- |
| Кворум | 81% от всех членов DAO |
| Порог одобрения | 81% от проголосовавших |
| Минимальная длительность | 1 час |
| Максимальная длительность | 30 дней |
| Кулдаун на предложения | 24 часа |
| Grace period для штрафа | 24 часа |

### Архитектурные решения

- **Интеграция с Aragon OSx** — наследование от `DaoAuthorizableUpgradeable` для корректной работы системы разрешений
- **Оптимизация стека EVM** — включён режим `viaIR` в Hardhat для обхода ограничения в 16 переменных стека
- **Совместимость с OpenZeppelin v5** — адаптация импортов под новую структуру пакетов
- **Правильная инициализация** — использование `__DaoAuthorizableUpgradeable_init()` для upgradeable-паттерна

---

## 📁 Структура проекта

```text
vechecodex-dao-eth/
├── contracts/
│   ├── VecheToken.sol                      # Основной soulbound токен (ERC-6884)
│   ├── verifiers/
│   │   ├── IVerifier.sol                   # Интерфейс верификатора
│   │   ├── GitcoinPassportVerifier.sol     # Верификатор Gitcoin Passport
│   │   ├── WorldIDVerifier.sol             # Верификатор World ID (ZK-proof)
│   │   └── WebOfTrustVerifier.sol          # Верификатор сети доверия
│   ├── plugins/
│   │   ├── IncentivizedVecheVotingPlugin.sol  # Плагин голосования с вознаграждениями
│   │   └── IncentivizedVecheVotingSetup.sol   # Setup-контракт для установки плагина
│   └── mocks/
│       ├── DAOMock.sol                     # Мок DAO для тестирования
│       └── VecheTokenMock.sol              # Мок токена для тестирования
├── scripts/
│   ├── 01-deploy-verifiers.ts              # Деплой верификаторов
│   ├── 02-deploy-token.ts                  # Деплой токена VECHE
│   ├── 03-create-dao.ts                    # Создание DAO в Aragon
│   └── 04-setup-dao.ts                     # Настройка DAO
├── test/
│   ├── VecheToken.test.ts                  # Тесты контракта токена (6 тестов)
│   └── IncentivizedVecheVotingPlugin.test.ts  # Тесты плагина (7 тестов)
├── legal/
│   ├── manifesto.txt                       # Манифест проекта
│   ├── manifesto.txt.ots                   # Сертификат OpenTimestamps (Bitcoin)
│   └── README-legal.md                     # Инструкция по проверке подлинности
├── hardhat.config.ts                       # Конфигурация Hardhat (с viaIR)
├── package.json                            # Зависимости проекта
├── tsconfig.json                           # Конфигурация TypeScript
├── .env.example                            # Шаблон переменных окружения
├── .gitignore                              # Игнорируемые файлы
├── README.md                               # Документация (этот файл)
└── LICENSE                                 # Лицензия GPL-3.0
```

---

## 🛠️ Технологический стек

- **Solidity `^0.8.26`** — язык смарт-контрактов
- **Hardhat** — среда разработки и тестирования
- **Aragon OSx (`commons-contracts`)** — фреймворк для DAO
- **OpenZeppelin Contracts v5** — безопасные базовые контракты
- **Arbitrum One** — L2-сеть для низких комиссий
- **TypeScript** — скрипты и тесты
- **Ethers.js v6** — библиотека для взаимодействия с Ethereum
- **OpenTimestamps** — фиксация авторства в блокчейне Bitcoin

---

## ⚙️ Конфигурация Hardhat

Проект использует расширенную конфигурацию компилятора для оптимизации газа и обхода ограничений стека EVM:

```typescript
// hardhat.config.ts
export default {
  solidity: {
    version: "0.8.26",
    settings: {
      viaIR: true, // Включено для обхода "Stack too deep"
      optimizer: {
        enabled: true,
        runs: 200,
      },
    },
  },
  networks: {
    arbitrum: {
      url: "https://arb1.arbitrum.io/rpc",
      chainId: 42161,
    },
    arbitrumSepolia: {
      url: "https://sepolia-rollup.arbitrum.io/rpc",
      chainId: 421614,
    },
  },
};
```

---

## 🚀 Быстрый старт

### 1. Клонирование и установка

```bash
git clone https://github.com/AlekseyKostikov66/vechecodex-dao-eth.git
cd vechecodex-dao-eth
npm install
```

### 2. Настройка окружения

```bash
cp .env.example .env
```

Отредактируйте `.env`:

- `PRIVATE_KEY` — приватный ключ кошелька деплоера
- `ARBISCAN_API_KEY` — ключ API для верификации контрактов

### 3. Компиляция

```bash
npm run compile
# или
npx hardhat compile
```

### 4. Тестирование

```bash
npm run test
# или
npx hardhat test
```

---

## 📦 Развёртывание

### Тестовая сеть (Arbitrum Sepolia)

Получите тестовые ETH: <https://faucet.quicknode.com/arbitrum/sepolia>

```bash
# 1. Деплой верификаторов
npm run deploy:verifiers:sepolia

# 2. Деплой токена VECHE
npm run deploy:token:sepolia

# 3. Создание DAO в Aragon
npm run deploy:dao:sepolia

# 4. Настройка DAO (добавление верификаторов)
npm run setup:sepolia
```

### Основная сеть (Arbitrum One)

> ⚠️ **Внимание:** требует реальных ETH для оплаты газа (~$5–20).

```bash
npm run deploy:verifiers:mainnet
npm run deploy:token:mainnet
npm run deploy:dao:mainnet
npm run setup:mainnet
```

### Верификация контрактов на Arbiscan

```bash
npx hardhat verify --network arbitrum <CONTRACT_ADDRESS>
```

---

## 🌐 Домен VECHECODEX

После деплоя зарегистрируйте домены:

- `vechecodex.eth` — основной бренд (через [app.ens.domains](https://app.ens.domains))
- `vechecodex.dao.eth` — технический адрес DAO (регистрируется автоматически при создании DAO через Aragon)

---

## 📜 Манифест и авторство

Манифест проекта зафиксирован в блокчейне Bitcoin через **OpenTimestamps** и распространяется под лицензией **Creative Commons BY-SA 4.0**.

- 📄 **Манифест:** [`legal/manifesto.txt`](legal/manifesto.txt)
- 🔐 **Сертификат OpenTimestamps:** [`legal/manifesto.txt.ots`](legal/manifesto.txt.ots)
- 📋 **Инструкция по проверке:** [`legal/README-legal.md`](legal/README-legal.md)
- 🌐 **Онлайн-версия:** <https://alekseykostikov66.github.io/vechecodex-dao/legal/manifesto.txt>

---

## 🔐 Безопасность

- Перед mainnet-деплоем обязательно проведите аудит смарт-контрактов
- Используйте мультисиг (**Gnosis Safe**) для управления DAO
- Проверьте актуальность адресов Aragon OSx на <https://devs.aragon.org/docs/osx/deployments/>
- Храните приватные ключи в аппаратных кошельках
- Никогда не коммитьте файл `.env` в репозиторий

---

## 📊 Адреса контрактов

После деплоя заполните таблицу:

| Контракт | Arbitrum Sepolia | Arbitrum One |
| --- | --- | --- |
| GitcoinPassportVerifier | TBD | TBD |
| WorldIDVerifier | TBD | TBD |
| WebOfTrustVerifier | TBD | TBD |
| VecheToken | TBD | TBD |
| IncentivizedVecheVotingPlugin | TBD | TBD |
| IncentivizedVecheVotingSetup | TBD | TBD |
| DAO (Aragon) | TBD | TBD |

---

## 🗺️ Дорожная карта

### ✅ Завершено

- Ядро: `VecheToken` (ERC-6884 soulbound)
- Верификатор Gitcoin Passport
- Верификатор World ID (ZK-proof)
- Верификатор Web of Trust
- `IncentivizedVecheVotingPlugin` — плагин голосования с вознаграждениями
- `IncentivizedVecheVotingSetup` — setup-контракт для установки плагина
- Интеграция с Aragon OSx `commons-contracts`
- Оптимизация `viaIR` для обхода ограничений стека EVM
- Совместимость с OpenZeppelin v5
- Полный набор тестов (13 passing)
- Развёртывание на Arbitrum (конфигурация)
- Манифест проекта с фиксацией в Bitcoin
- Лицензирование (GPL-3.0 + CC BY-SA 4.0)
- Публичный сайт на GitHub Pages
- Упрощение архитектуры (казна в ETH вместо кастомного токена)

### 🔄 В разработке

- Реализация функции `vote()` с подсчётом голосов
- Реализация `penalizeNonVoters()` для штрафов
- Полная логика `canExecute()` и `hasSucceeded()` с проверкой кворума
- Frontend (React + wagmi)
- Интеграция с The Graph
- Аудит безопасности
- Регистрация `vechecodex.eth` в ENS
- Тестовый деплой на Arbitrum Sepolia

---

## 📜 Лицензии

Проект использует двойное лицензирование:

- **Смарт-контракты и код** — GNU General Public License v3.0 (см. файл [`LICENSE`](LICENSE))
- **Манифест, документация и текстовые материалы** — Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0) (см. [`legal/manifesto.txt`](legal/manifesto.txt) и [`legal/LICENSE-docs.txt`](legal/LICENSE-docs.txt))

---

## 🤝 Вклад

Мы приветствуем вклад в проект! Пожалуйста:

1. Создайте fork репозитория
2. Создайте ветку для вашей функции (`git checkout -b feature/amazing-feature`)
3. Закоммитьте изменения (`git commit -m 'Add amazing feature'`)
4. Запушьте в ветку (`git push origin feature/amazing-feature`)
5. Откройте Pull Request

---

## 📞 Контакты и ресурсы

- 🌐 **Сайт проекта:** <https://alekseykostikov66.github.io/vechecodex-eth/> 

- 💻 **GitHub:** <https://github.com/AlekseyKostikov66/vechecodex-dao-eth>

- 📜 **Манифест онлайн:** <https://alekseykostikov66.github.io/vechecodex-dao/legal/manifesto.txt>

- 📱 **Telegram:** <https://t.me/vechecodex>

- 🏛️ **DAO:** `vechecodex.dao.eth` (после регистрации)

- 🌍 **Домен:** `vechecodex.eth` (после регистрации)

---

**VECHECODEX DAO © 2026 Aleksey Kostikov. Возвращение Вече.**

> «Вече — это собрание свободных граждан, где голос каждого имеет значение»
