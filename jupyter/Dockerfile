FROM python:3.10-slim-bookworm

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      openjdk-17-jre-headless \
      procps \
      curl \
 && rm -rf /var/lib/apt/lists/*

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH="${JAVA_HOME}/bin:${PATH}"

RUN pip install --no-cache-dir \
      "pyspark==3.5.8" \
      "numpy<2" \
      "pandas<2.3" \
      jupyterlab \
      matplotlib \
      seaborn \
      scipy \
      scikit-learn \
      ipympl \
      ipywidgets \
      mplcursors

WORKDIR /work

EXPOSE 8888 4040

CMD ["jupyter", "lab", "--ip=0.0.0.0", "--port=8888", "--no-browser", "--allow-root", "--ServerApp.token=", "--notebook-dir=/work"]
