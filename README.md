# LibreChat Deploy Package

이 저장소는 LibreChat를 다음 구성으로 바로 배포할 수 있게 정리한 패키지입니다.

- Docker Compose 기반 배포
- Ollama를 OpenAI-compatible custom endpoint로 연결
- Web Search UI 활성화
- `korean-law-mcp`를 MCP 서버로 기본 등록
- MongoDB, Meilisearch, pgvector, RAG API 포함

## 포함된 설정

- [`librechat.yaml`](./librechat.yaml)
  - Ollama endpoint 등록
  - Web Search UI 활성화
  - MCP 서버 `korean-law` 등록
- [`deploy-compose.yml`](./deploy-compose.yml)
  - 배포용 API / NGINX / MongoDB / Meilisearch / Vector DB / RAG API
- [`deploy-compose.local.yml`](./deploy-compose.local.yml)
  - Windows 환경에서 MongoDB bind mount 문제를 피하기 위한 named volume override

## 요구 사항

- Docker Desktop
- 호스트 머신에서 실행 중인 Ollama
- Ollama 모델
  - `qwen3.5:latest`
  - `gemma4:latest`

Ollama가 호스트에서 `11434` 포트로 열려 있어야 하며, API 컨테이너는 `host.docker.internal`로 접근합니다.

## 필수 설정

배포 전 [`.env`](./.env)에서 아래 항목은 반드시 확인하십시오.

- `OPEN_LAW_ID`
  - 국가법령정보센터 Open API ID
- `JWT_SECRET`
- `JWT_REFRESH_SECRET`
- `CREDS_KEY`
- `CREDS_IV`

현재 `.env`에는 기본 시크릿 값이 들어 있으므로 외부 배포 전 교체가 필요합니다.

선택 설정:

- `SERPER_API_KEY`
  - Web Search 검색 공급자
- `OPENAI_API_KEY`
  - 이 패키지는 Ollama 기준이므로 필수는 아님

## 실행 방법

Windows에서 가장 빠른 설치:

```bat
install.bat
```

이 스크립트는 다음을 순서대로 처리합니다.

- Docker Desktop 확인
- Ollama 확인
- 기본 모델 확인 및 pull
- Docker Compose 스택 기동

프로젝트 루트에서 실행:

```powershell
docker compose -f deploy-compose.yml -f deploy-compose.local.yml up -d
```

접속 주소:

```text
http://localhost
http://localhost:3080
```

중지:

```powershell
docker compose -f deploy-compose.yml -f deploy-compose.local.yml down
```

로그 확인:

```powershell
docker compose -f deploy-compose.yml -f deploy-compose.local.yml logs -f api
```

## Ollama 연결 방식

이 패키지는 LibreChat custom endpoint를 사용해 Ollama를 OpenAI-compatible API로 연결합니다.

- Base URL: `http://host.docker.internal:11434/v1`
- 기본 모델 목록:
  - `qwen3.5:latest`
  - `gemma4:latest`

Ollama 쪽에 모델이 없으면 먼저 받아와야 합니다.

```powershell
ollama pull qwen3.5:latest
ollama pull gemma4:latest
```

## Korean Law MCP

기본 등록된 MCP 서버:

- 이름: `korean-law`
- 실행 방식: `uvx korean-law-mcp`

등록된 도구:

- `search_korean_law`
- `search_law_articles`
- `search_legal_terms`
- `search_statutory_interpretations`
- `get_statute_attachments`
- `read_legal_resource`
- `explore_legal_chain`

실제 사용을 위해서는 `.env`의 `OPEN_LAW_ID` 값이 필요합니다.

## Web Search

Web Search UI는 활성화되어 있습니다. 실제 검색 기능 사용 시에는 공급자 키를 넣어야 합니다.

최소 구성:

- `SERPER_API_KEY`

UI에서는 도구 메뉴에서 `웹 검색`을 켜서 사용합니다.

## 권장 배포 절차

1. Docker Desktop 실행
2. Ollama 실행
3. 필요한 모델 pull
4. `.env`에서 시크릿과 `OPEN_LAW_ID` 설정
5. `docker compose -f deploy-compose.yml -f deploy-compose.local.yml up -d`
6. 브라우저에서 접속 후 계정 생성 또는 로그인
7. Ollama 모델 선택
8. 필요 시 Web Search와 `korean-law` MCP 활성화

## 문제 해결

### Ollama가 404를 반환하는 경우

`librechat.yaml`의 base URL이 `/v1`까지 포함되어야 합니다.

정상 값:

```yaml
baseURL: 'http://host.docker.internal:11434/v1'
```

### 로그인은 되는데 MCP / Web Search가 안 보이는 경우

브라우저 새로고침 후 채팅 입력창의 도구 메뉴를 확인하십시오.

- Web Search는 도구 메뉴에서 켜거나 핀할 수 있습니다.
- MCP는 `mcpServers.use: true` 권한이 있어야 보입니다.

### Windows에서 MongoDB가 기동 실패하는 경우

`deploy-compose.local.yml`을 같이 사용해야 합니다. 이 파일은 MongoDB를 bind mount 대신 named volume으로 올립니다.

## 참고

이 패키지는 LibreChat 원본을 기반으로 한 배포용 구성입니다. 원본 프로젝트 문서와 기능 전체 설명보다, 현재 포크를 실제로 띄우는 절차에 초점을 맞춰 정리했습니다.
