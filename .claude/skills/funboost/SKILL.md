---
name: funboost
description: funboost 分布式函数调度框架使用指南。当用户编写分布式任务、消息队列消费函数、使用 @boost 装饰器、BoosterParams 配置、或检查 funboost 代码错误时自动激活。
---

# Funboost 分布式函数调度框架 Skill

## 概述

funboost 是 Python 全功能分布式函数调度框架，核心特性：
- **@boost 装饰器**：任意函数 → 分布式函数
- **40+ 消息队列**：RabbitMQ、Redis、Kafka、SQLite 等
- **多并发模式**：threading、gevent、eventlet、asyncio

## 快速开始

```python
from funboost import boost, BoosterParams, BrokerEnum, ctrl_c_recv

@boost(BoosterParams(
    queue_name="my_queue",           # 队列名（必填）
    broker_kind=BrokerEnum.REDIS,    # 消息队列类型
    concurrent_num=10,               # 并发数
    qps=5,                           # 每秒执行次数限制
))
def my_task(x, y):
    return x + y

# 发布任务
my_task.push(1, 2)           # 位置参数
my_task.push(x=1, y=2)       # 关键字参数

# 启动消费
my_task.consume()
ctrl_c_recv()  # 阻塞主线程
```

## 核心 API 速查

### 1. @boost 装饰器
```python
@boost(BoosterParams(queue_name="xxx", ...))
def func(...): ...
```

### 2. 发布任务
```python
func.push(arg1, arg2)              # 位置参数
func.push(a=1, b=2)                # 关键字参数
func.publish(msg={"a": 1, "b": 2}) # 字典消息
await func.aio_push(...)           # asyncio 异步发布
```

### 3. 启动消费
```python
func.consume()                     # 单进程消费
func.multi_process_consume(4)      # 多进程消费
BoostersManager.consume_all_queues()  # 启动所有队列
```

### 4. 常用 BoosterParams 参数
| 参数 | 类型 | 说明 |
|------|------|------|
| `queue_name` | str | 队列名（必填） |
| `broker_kind` | BrokerEnum | 消息队列类型 |
| `concurrent_num` | int | 并发数，默认 50 |
| `qps` | float | 每秒执行次数限制 |
| `max_retry_times` | int | 最大重试次数，默认 3 |
| `retry_interval` | float | 重试间隔秒数 |
| `concurrent_mode` | ConcurrentModeEnum | 并发模式 |
| `is_using_rpc_mode` | bool | 开启 RPC 模式 |
| `function_timeout` | float | 函数超时秒数 |

### 5. BrokerEnum 常用值
- `REDIS` / `REDIS_ACK_ABLE` - Redis 队列
- `RABBITMQ_AMQPSTORM` / `RABBITMQ` - RabbitMQ
- `KAFKA` / `KAFKA_CONFLUENT` - Kafka
- `SQLITE_QUEUE` - SQLite 本地队列（开发测试用）
- `MEMORY_QUEUE` - 内存队列（单进程测试用）

### 6. ConcurrentModeEnum
- `THREADING` - 线程并发（默认）
- `ASYNC` - asyncio 协程
- `GEVENT` - gevent 协程
- `EVENTLET` - eventlet 协程
- `SINGLE_THREAD` - 单线程

## 详细参考

- [API_REFERENCE.md](API_REFERENCE.md) - 完整 API 参数说明
- [COMMON_ERRORS.md](COMMON_ERRORS.md) - 常见错误和检查清单

## 代码审查检查点

当审查 funboost 代码时，检查以下问题：

1. **BoosterParams 参数拼写**
   - `queue_name` 不是 `queue`
   - `broker_kind` 不是 `broker` 或 `broker_type`
   - `concurrent_num` 不是 `concurrency`
   - `max_retry_times` 不是 `retry_times` 或 `retries`

2. **BrokerEnum 值**
   - 使用 `BrokerEnum.REDIS` 不是字符串 `"redis"`
   - `RABBITMQ_AMQPSTORM` 或别名 `RABBITMQ`，不是 `RABBIT_MQ`

3. **启动消费**
   - 确保调用 `.consume()` 启动消费者
   - 使用 `ctrl_c_recv()` 阻塞主线程防止退出

4. **asyncio 模式**
   - 函数必须是 `async def`
   - 设置 `concurrent_mode=ConcurrentModeEnum.ASYNC`

5. **RPC 模式**
   - 设置 `is_using_rpc_mode=True`
   - 需要配置 Redis 连接
