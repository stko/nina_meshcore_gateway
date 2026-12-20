FROM python:3

COPY ./python/plugins /python/plugins
COPY ./python/*.py /python
COPY ./static /static
RUN git clone  --depth 1 https://github.com/stko/was.git && ls was && mkdir -p /python/volumes && pip install ./was meshcore python-statemachine requests

WORKDIR /python
CMD [ "python", "nina_meshcore_gateway.py" ]

EXPOSE 8000