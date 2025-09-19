# Stage 1: Build the executable using stack
FROM fpco/stack-build:lts-22.7 AS builder

WORKDIR /app

# Copy project configuration
COPY stack.yaml package.yaml ./

# Install system dependencies for Haskell packages (e.g., for postgresql-simple)
RUN apt-get update && apt-get install -y libpq-dev libssl-dev && rm -rf /var/lib/apt/lists/*

# Install dependencies. This layer is cached as long as the config files don't change.
RUN stack build --only-dependencies

# Copy the rest of the source code
# Create the 'app' directory and copy the main source file into it, as expected by package.yaml
COPY ./ ./

# Build the project and copy the executable to a known location
RUN stack build --copy-bins --local-bin-path /usr/local/bin

# Stage 2: Create a minimal runtime image
FROM debian:12-slim

# Install necessary runtime libraries (like GMP and libpq for PostgreSQL)
RUN apt-get update && apt-get install -y --no-install-recommends libgmp10 libpq5 && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy the executable from the builder stage
COPY --from=builder /usr/local/bin/haskell-server-exe .

CMD ["./haskell-server-exe"]