# Code Architecture & Testing

## 1. Core-Adapter-Service Separation
Always use core-adapter-service separation for projects larger than a script or two:

- **Core**: Holds pure functions and data models. Put as much code into core as possible. Core should hold small, atomic operations on data.
- **Adapters**: The communication channel to outside the process (even communicating with the OS can require an adapter).
  - Only build an adapter when the communication code is more than a few lines, or holds knowledge used in multiple places.
  - Adapters return data models from core.
- **Service**: Binds core and adapters together. Generally gets data from adapters, updates/processes it using functions from core, and acts on the result using adapters again. Service holds high-level flows.
- **Entrypoints**: When multiple modules in one project use this pattern, add an entrypoints file that is the only place other modules import from.

## 2. Unit Tests
- Write unit tests when needed.
- Never use patching or magic mocks in unit tests, except where there is no other reasonable option.

## 3. AAA Test Structure
- Use the AAA (Arrange, Act, Assert) methodology when writing tests.
- Begin each section with a comment (e.g., `# Arrange`, `# Act`, `# Assert`).
- Do not add any other comments in tests.
