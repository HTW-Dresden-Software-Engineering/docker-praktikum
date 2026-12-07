# Vue.js User Management Frontend

This frontend application provides a web interface for a user management system, built with Vue 3 and TypeScript. It communicates with a FastAPI backend to perform CRUD operations on user data.

## Technologies

- **Vue 3**: Progressive JavaScript framework
- **TypeScript**: Type-safe JavaScript
- **Vite**: Next-generation frontend build tool
- **Tailwind CSS**: Utility-first CSS framework
- **ESLint & Prettier**: Code quality and formatting
- **Docker**: Containerization

## Features

The frontend application provides user interface components for:

- Listing all users
- Creating new users
- Retrieving user details by ID
- Updating existing user information
- Deleting users

## Project Setup

### Prerequisites

- Node.js (>= 24)
- pnpm

### Installation

```bash
# Install dependencies
pnpm install
```

### Development

```bash
# Start development server
pnpm dev
```

The development server will run on <http://localhost:5173> by default.

### Build for Production

```bash
# Build for production
pnpm build
```

### Type Checking

```bash
# Run type checking
pnpm type-check
```

### Linting

```bash
# Lint the codebase
pnpm lint
```

### Formatting

```bash
# Format the codebase
pnpm format
```

## Docker Integration

The frontend is containerized with a multi-stage build (`1_base_image.Dockerfile`):

1. **`deps`**: Node.js + pnpm install the exact versions from `pnpm-lock.yaml`
2. **`dev`**: Vite dev server with hot reload, used by `../compose.dev.yaml` (skipped in normal builds)
3. **`build-stage`**: builds the app into static files
4. **`production-stage`**: nginx serves the static files and forwards `/api/` requests to the backend

```bash
docker build -t frontend-example -f 1_base_image.Dockerfile .
docker run -d -p 8080:80 --network <network-with-a-container-named-backend> frontend-example
```

### Configuration

- `VITE_API_URL`: base URL the browser uses for API calls. **Build time**: set with `--build-arg`, default `/api`. For `pnpm dev` it comes from `.env` (`http://localhost:8000`). `.env` is excluded from the image by `.dockerignore`.
- `BACKEND_URL`: where nginx forwards `/api/` requests. **Runtime**: set with `docker run -e`, default `http://backend:8000`.

### Configuration Files

#### Build and Development

- **`vite.config.ts`**: Configures the Vite build tool, including plugins, server settings, and build options
- **`tsconfig.json`**: Main TypeScript configuration defining compiler options and project settings
- **`tsconfig.app.json`**: App-specific TypeScript settings for source code compilation
- **`tsconfig.node.json`**: TypeScript configuration for build scripts and Node.js environments
- **`package.json`**: Project metadata, dependencies, and npm/pnpm scripts
- **`pnpm-lock.yaml`**: Dependency lock file ensuring consistent installations

#### Code Quality

- **`eslint.config.ts`**: ESLint rules and configurations for code linting
- **`.prettierrc.json`**: Code formatting standards
- **`.editorconfig`**: Editor settings for consistent coding styles across IDEs

#### Docker and Deployment

- **`1_base_image.Dockerfile`**: Multi-stage Docker configuration for building and deploying the application
- **`nginx.conf.template`**: nginx configuration; `${BACKEND_URL}` is filled in when the container starts
- **`.dockerignore`**: Files to exclude from Docker build context

#### Version Control

- **`.gitignore`**: Files and directories excluded from Git versioning

## Project Structure

```
vuejs/
├── public/            # Static assets
├── src/
│   ├── assets/        # Asset files (CSS, images)
│   ├── components/    # Vue components
│   │   ├── TheCreateUser.vue    # Create user form
│   │   ├── TheDeleteUser.vue    # Delete user component
│   │   ├── TheGetUserById.vue   # User details by ID
│   │   ├── TheListUsers.vue     # List all users
│   │   └── ThePutUser.vue       # Update user component
│   ├── lib/           # Utility functions
│   ├── types/         # TypeScript type definitions
│   ├── App.vue        # Root Vue component
│   └── main.ts        # Application entry point
├── index.html         # HTML entry point
├── vite.config.ts     # Vite configuration
├── tsconfig.json      # TypeScript configuration
├── eslint.config.ts   # ESLint configuration
├── nginx.conf.template      # nginx configuration (template)
└── 1_base_image.Dockerfile  # Docker configuration
```

## API Integration

The frontend communicates with the backend API to perform CRUD operations. The API base URL is configured through the `VITE_API_URL` environment variable. Vite writes it into the bundle when the app is built, so it cannot be changed without rebuilding.
