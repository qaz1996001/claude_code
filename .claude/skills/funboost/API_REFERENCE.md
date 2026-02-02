# Funboost API 完整参考

## 核心导入

```python
from funboost import (
    boost,                  # 核心装饰器
    BoosterParams,          # 参数配置类
    BrokerEnum,             # 消息队列枚举
    ConcurrentModeEnum,     # 并发模式枚举
    PriorityConsumingControlConfig,  # 优先级/延时配置
    ApsJobAdder,            # 定时任务添加器
    ctrl_c_recv,            # 阻塞主线程工具
    fct,                    # 当前任务上下文
    BoostersManager,        # 消费者管理器
    AsyncResult,            # 同步 RPC 结果对象
    AioAsyncResult,         # asyncio RPC 结果对象
    FunctionResultStatusPersistanceConfig,  # 结果持久化配置
)
```

## BoosterParams 完整参数

### 必填参数
| 参数 | 类型 | 说明 |
|------|------|------|
| `queue_name` | str | 队列名称，全局唯一 |

### 消息队列配置
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `broker_kind` | str | `BrokerEnum.SQLITE_QUEUE` | 消息队列类型 |
| `project_name` | str | None | 项目名称，用于隔离 |

### 并发配置
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `concurrent_mode` | str | `ConcurrentModeEnum.THREADING` | 并发模式 |
| `concurrent_num` | int | 50 | 并发数量 |
| `qps` | float | None | 每秒执行次数限制 |
| `is_using_distributed_frequency_control` | bool | False | 分布式控频（需 Redis） |

### 重试配置
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `max_retry_times` | int | 3 | 最大重试次数 |
| `retry_interval` | float | 0 | 重试间隔秒数 |
| `is_push_to_dlx_queue_when_retry_max_times` | bool | False | 重试耗尽后推送死信队列 |

### 超时配置
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `function_timeout` | float | None | 函数执行超时秒数 |
| `msg_expire_senconds` | float | None | 消息过期秒数 |

### RPC 模式
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `is_using_rpc_mode` | bool | False | 开启 RPC 模式 |
| `rpc_result_expire_seconds` | int | 1800 | RPC 结果过期秒数 |
| `rpc_timeout` | int | 1800 | RPC 超时秒数 |

### 任务过滤（去重）
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `do_task_filtering` | bool | False | 开启任务过滤 |
| `task_filtering_expire_seconds` | int | 0 | 过滤有效期秒数 |

### 日志配置
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `log_level` | int | logging.DEBUG | 日志级别 |
| `logger_prefix` | str | '' | 日志前缀 |
| `create_logger_file` | bool | True | 创建日志文件 |
| `is_print_detail_exception` | bool | True | 打印详细异常 |
| `is_show_message_get_from_broker` | bool | False | 显示获取的消息 |

### 结果持久化
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `function_result_status_persistance_conf` | FunctionResultStatusPersistanceConfig | - | 结果持久化配置 |

### 分组与自动启动
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `booster_group` | str | None | 消费函数分组名 |
| `is_auto_start_consuming_message` | bool | False | 自动启动消费 |

### 心跳监控
| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `is_send_consumer_hearbeat_to_redis` | bool | False | 发送心跳到 Redis |

---

## BrokerEnum 完整列表

### 推荐使用
| 枚举值 | 说明 |
|--------|------|
| `RABBITMQ_AMQPSTORM` / `RABBITMQ` | RabbitMQ（推荐生产环境） |
| `REDIS` | Redis 列表队列 |
| `REDIS_ACK_ABLE` | Redis 可确认队列 |
| `REDIS_STREAM` | Redis Stream |
| `KAFKA` / `KAFKA_CONFLUENT` | Kafka |
| `SQLITE_QUEUE` / `PERSISTQUEUE` | SQLite 本地队列 |
| `MEMORY_QUEUE` / `LOCAL_PYTHON_QUEUE` | 内存队列 |

### 其他支持
| 枚举值 | 说明 |
|--------|------|
| `MONGOMQ` | MongoDB |
| `NSQ` | NSQ |
| `ROCKETMQ` | RocketMQ |
| `PULSAR` | Apache Pulsar |
| `MQTT` | MQTT |
| `NATS` | NATS |
| `ZEROMQ` | ZeroMQ |
| `KOMBU` | Kombu |
| `SQLACHEMY` | SQLAlchemy |
| `CELERY` | Celery |
| `DRAMATIQ` | Dramatiq |
| `HUEY` | Huey |
| `RQ` | RQ |
| `NAMEKO` | Nameko |

---

## ConcurrentModeEnum

| 枚举值 | 说明 |
|--------|------|
| `THREADING` | 线程并发（默认） |
| `ASYNC` | asyncio 协程 |
| `GEVENT` | gevent 协程 |
| `EVENTLET` | eventlet 协程 |
| `SINGLE_THREAD` / `SOLO` | 单线程 |

---

## Booster 对象方法

被 `@boost` 装饰的函数成为 `Booster` 对象，具有以下方法：

### 发布任务
```python
# 位置参数
func.push(arg1, arg2)

# 关键字参数
func.push(x=1, y=2)

# 字典消息
func.publish(msg={"x": 1, "y": 2})

# 带控制配置
func.publish(
    msg={"x": 1},
    priority_control_config=PriorityConsumingControlConfig(
        countdown=5,      # 延迟 5 秒执行
        filter_str="xxx"  # 自定义过滤字符串
    )
)

# asyncio 异步发布
await func.aio_push(x=1, y=2)
await func.aio_publish(msg={"x": 1})
```

### 启动消费
```python
# 单进程启动
func.consume()

# 多进程启动
func.multi_process_consume(process_num=4)
# 或别名
func.mp_consume(process_num=4)
```

### RPC 获取结果
```python
# 同步方式
result: AsyncResult = func.push(1, 2)
print(result.result)  # 阻塞等待结果

# asyncio 方式
result: AioAsyncResult = await func.aio_push(1, 2)
print(await result.result)
```

---

## BoostersManager 管理器

```python
from funboost import BoostersManager

# 启动多个队列
BoostersManager.consume_queues("queue1", "queue2")

# 启动所有队列
BoostersManager.consume_all_queues()

# 启动分组
BoostersManager.consume_group("my_group")

# 多进程启动
BoostersManager.multi_process_consume_queues(queue1=2, queue2=3)
BoostersManager.multi_process_consume_all_queues(process_num=4)

# 获取 Booster
booster = BoostersManager.get_booster("queue_name")
```

---

## PriorityConsumingControlConfig

用于单个任务的控制配置：

```python
from funboost import PriorityConsumingControlConfig

config = PriorityConsumingControlConfig(
    countdown=5,                    # 延迟执行秒数
    eta="2025-01-01 10:00:00",     # 指定执行时间
    function_timeout=30,            # 覆盖函数超时
    max_retry_times=5,              # 覆盖重试次数
    is_using_rpc_mode=True,         # 覆盖 RPC 模式
    filter_str="custom_filter",     # 自定义过滤字符串
)

func.publish(msg={"x": 1}, priority_control_config=config)
```

---

## ApsJobAdder 定时任务

```python
from funboost import ApsJobAdder

# 创建定时任务添加器
adder = ApsJobAdder(
    booster=my_func,        # Booster 对象
    job_store_kind='memory' # 'memory' 或 'redis'
)

# 间隔执行
adder.add_push_job(
    trigger='interval',
    seconds=10,
    args=(1, 2),
    id='my_job_id'
)

# 定时执行
adder.add_push_job(
    trigger='date',
    run_date='2025-01-01 10:00:00',
    args=(1, 2)
)

# Cron 表达式
adder.add_push_job(
    trigger='cron',
    hour=8,
    minute=30,
    args=(1, 2)
)
```

---

## fct 当前任务上下文

在消费函数内部获取任务信息：

```python
from funboost import fct

@boost(BoosterParams(queue_name="xxx"))
def my_task(x):
    # 获取任务 ID
    task_id = fct.task_id

    # 获取函数参数
    params = fct.function_params

    # 获取完整消息
    full_msg = fct.full_msg

    # 获取执行状态
    status = fct.function_result_status
    run_times = status.run_times  # 当前运行次数
    publish_time = status.publish_time_format  # 发布时间

    # 获取日志器
    logger = fct.logger
    logger.info("Processing...")
```

---

## FunctionResultStatusPersistanceConfig

结果持久化配置：

```python
from funboost import FunctionResultStatusPersistanceConfig

config = FunctionResultStatusPersistanceConfig(
    is_save_status=True,     # 保存执行状态
    is_save_result=True,     # 保存执行结果
    expire_seconds=7*24*3600, # 过期时间（7天）
    is_use_bulk_insert=False  # 批量插入
)

@boost(BoosterParams(
    queue_name="xxx",
    function_result_status_persistance_conf=config
))
def my_task(x):
    return x * 2
```

---

## 配置文件 funboost_config.py

在项目根目录创建 `funboost_config.py` 覆盖默认配置：

```python
from funboost import BrokerConnConfig, FunboostCommonConfig

# Redis 配置
BrokerConnConfig.REDIS_HOST = '127.0.0.1'
BrokerConnConfig.REDIS_PORT = 6379
BrokerConnConfig.REDIS_PASSWORD = ''
BrokerConnConfig.REDIS_DB = 7

# RabbitMQ 配置
BrokerConnConfig.RABBITMQ_USER = 'guest'
BrokerConnConfig.RABBITMQ_PASS = 'guest'
BrokerConnConfig.RABBITMQ_HOST = '127.0.0.1'
BrokerConnConfig.RABBITMQ_PORT = 5672

# Kafka 配置
BrokerConnConfig.KAFKA_BOOTSTRAP_SERVERS = ['127.0.0.1:9092']

# MongoDB 配置
BrokerConnConfig.MONGO_CONNECT_URL = 'mongodb://127.0.0.1:27017'
```
