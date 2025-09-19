FROM haskell:8.10.7

# Debian Buster sources (archived) and install build tools
RUN sed -i 's|http://deb.debian.org/debian|http://archive.debian.org/debian|g' /etc/apt/sources.list && \
    sed -i 's|http://security.debian.org/|http://archive.debian.org/|g' /etc/apt/sources.list && \
    echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/99no-check-valid-until && \
    apt-get update && apt-get install -y build-essential libgmp-dev zlib1g-dev curl unzip

WORKDIR /app

# Make LibTorch accessible at runtime
ENV LD_LIBRARY_PATH=/app/libtorch/lib:/usr/local/lib:/usr/lib

# Download libtorch 
RUN curl -L https://github.com/hasktorch/libtorch-binary-for-ci/releases/download/1.8.0/cpu-libtorch-cxx11-abi-shared-with-deps-latest.zip -o libtorch.zip && \
    unzip libtorch.zip && rm libtorch.zip

# Copy dependencies, install GHC and dependencies
COPY stack.yaml ./
COPY *.cabal ./
RUN stack setup --install-ghc
RUN stack build --only-dependencies


# Download IMDB Large Movie Review Dataset
RUN curl -L -o /tmp/aclImdb_v1.tar.gz http://ai.stanford.edu/~amaas/data/sentiment/aclImdb_v1.tar.gz \
    && tar -xzf /tmp/aclImdb_v1.tar.gz -C /app \
    && rm -f /tmp/aclImdb_v1.tar.gz

COPY . .

# Build project
RUN stack build

EXPOSE 8080
ENTRYPOINT ["stack","exec","sentiment-app","--"]
CMD ["./aclImdb"]
