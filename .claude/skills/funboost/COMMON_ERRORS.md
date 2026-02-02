# Funboost 常见错误和检查清单

## 代码审查检查清单

当审查或编写 funboost 代码时，按以下清单检查：

### 1. BoosterParams 参数名称错误

| 错误写法 | 正确写法 |
|----------|----------|
| `queue` | `queue_name` |
| `broker` / `broker_type` | `broker_kind` |
| `concurrency` / `concurrent` | `concurrent_num` |
| `retry_times` / `retries` | `max_retry_times` |
| `timeout` | `function_timeout` |
| `rpc` / `rpc_mode` | `is_using_rpc_mode` |
| `filter` / `filtering` | `do_task_filtering` |

### 2. BrokerEnum 使用错误

```python
# 错误：使用字符串
broker_kind="redis"          # 错误
broker_kind="REDIS"          # 错误
broker_kind="rabbitmq"       # 错误

# 正确：使用枚举
broker_kind=BrokerEnum.REDIS
broker_kind=BrokerEnum.RABBITMQ  # 或 RABBITMQ_AMQPSTORM
broker_kind=BrokerEnum.KAFKA
```

### 3. 忘记启动消费者

```python
# 错误：只发布不消费
@boost(BoosterParams(queue_name="xxx"))
def my_task(x): ...

my_task.push(1)
# 缺少 my_task.consume()

# 正确
my_task.push(1)
my_task.consume()  # 必须启动消费
ctrl_c_recv()      # 阻塞主线程
```

### 4. asyncio 模式配置错误

```python
# 错误：async 函数但没设置 ASYNC 模式
@boost(BoosterParams(queue_name="xxx"))
async def my_task(x):  # 错误！
    await asyncio.sleep(1)

# 正确
@boost(BoosterParams(
    queue_name="xxx",
    concurrent_mode=ConcurrentModeEnum.ASYNC  # 必须设置
))
async def my_task(x):
    await asyncio.sleep(1)
```

### 5. RPC 模式缺少 Redis 配置

```python
# 错误：开启 RPC 但未配置 Redis
@boost(BoosterParams(
    queue_name="xxx",
    broker_kind=BrokerEnum.SQLITE_QUEUE,  # SQLite 不支持 RPC
    is_using_rpc_mode=True
))
def my_task(x): ...

# 正确：RPC 需要 Redis 支持
# 1. 配置 funboost_config.py 中的 Redis 连接
# 2. 使用支持的 broker
@boost(BoosterParams(
    queue_name="xxx",
    broker_kind=BrokerEnum.REDIS,  # 或 RABBITMQ
    is_using_rpc_mode=True
))
def my_task(x): ...
```

### 6. push 和 publish 混淆

```python
# push：接受函数参数（位置参数或关键字参数）
my_task.push(1, 2)
my_task.push(x=1, y=2)

# publish：接受字典消息
my_task.publish(msg={"x": 1, "y": 2})
my_task.publish({"x": 1, "y": 2})  # 也可以

# 错误：push 传字典
my_task.push({"x": 1})  # 错误！这会把字典作为第一个参数
```

### 7. 分组消费配置错误

```python
# 错误：设置了分组但用 consume() 启动
@boost(BoosterParams(
    queue_name="xxx",
    booster_group="my_group"
))
def my_task(x): ...

my_task.consume()  # 可以，但不是分组启动

# 正确：使用分组启动
BoostersManager.consume_group("my_group")
```

### 8. 延时任务配置错误

```python
# 错误：在 BoosterParams 中配置延时
@boost(BoosterParams(
    queue_name="xxx",
    countdown=5  # 错误！BoosterParams 没有此参数
))

# 正确：在发布时使用 PriorityConsumingControlConfig
my_task.publish(
    msg={"x": 1},
    priority_control_config=PriorityConsumingControlConfig(
        countdown=5  # 延时 5 秒
    )
)
```

---

## 常见运行时错误

### 1. `AttributeError: 'function' object has no attribute 'push'`

**原因**：函数没有被 `@boost` 装饰

```python
# 错误
def my_task(x):
    return x

my_task.push(1)  # AttributeError

# 正确
@boost(BoosterParams(queue_name="xxx"))
def my_task(x):
    return x

my_task.push(1)  # OK
```

### 2. `Connection refused` / 连接失败

**原因**：消息队列服务未启动或配置错误

**检查**：
1. Redis/RabbitMQ/Kafka 服务是否运行
2. `funboost_config.py` 中的连接配置是否正确
3. 防火墙是否允许连接

### 3. 任务不执行 / 消费者无响应

**检查清单**：
1. 是否调用了 `.consume()` 启动消费
2. 是否有 `ctrl_c_recv()` 阻塞主线程
3. 消息队列服务是否正常
4. 查看日志文件（默认在 `/pythonlogs/` 目录）

### 4. `TypeError: xxx() got an unexpected keyword argument`

**原因**：发布的参数与函数签名不匹配

```python
@boost(BoosterParams(queue_name="xxx"))
def my_task(x, y):
    return x + y

# 错误：参数名不匹配
my_task.push(a=1, b=2)  # TypeError

# 正确
my_task.push(x=1, y=2)
my_task.push(1, 2)
```

### 5. RPC 超时

**原因**：
1. 消费者未启动
2. 任务执行时间超过 `rpc_timeout`
3. Redis 连接问题

**解决**：
```python
@boost(BoosterParams(
    queue_name="xxx",
    is_using_rpc_mode=True,
    rpc_timeout=60,  # 增加超时时间
    rpc_result_expire_seconds=120
))
```

### 6. 重试次数耗尽后任务丢失

**解决**：启用死信队列

```python
@boost(BoosterParams(
    queue_name="xxx",
    max_retry_times=3,
    is_push_to_dlx_queue_when_retry_max_times=True  # 推送到死信队列
))
```

---

## 性能问题检查

### 1. 消费速度慢

**检查**：
- `concurrent_num` 是否设置过小
- `qps` 是否限制过严
- 函数本身是否有 IO 阻塞

**优化**：
```python
@boost(BoosterParams(
    queue_name="xxx",
    concurrent_num=100,  # 增加并发
    # qps=None,          # 移除 QPS 限制
))
```

### 2. 内存占用高

**检查**：
- `concurrent_num` 是否设置过大
- 是否有内存泄漏

**优化**：
```python
# 使用多进程代替高并发
func.multi_process_consume(process_num=4)
```

### 3. 消息积压

**检查**：
- 消费速度是否跟得上发布速度
- 是否需要增加消费者实例

**优化**：
```python
# 多进程消费
func.multi_process_consume(process_num=8)

# 或分布式部署多个消费者实例
```

---

## 调试技巧

### 1. 开启详细日志

```python
@boost(BoosterParams(
    queue_name="xxx",
    log_level=logging.DEBUG,
    is_show_message_get_from_broker=True,  # 显示获取的消息
    is_print_detail_exception=True         # 打印详细异常
))
```

### 2. 使用 MEMORY_QUEUE 测试

```python
# 本地测试时使用内存队列，无需启动外部服务
@boost(BoosterParams(
    queue_name="xxx",
    broker_kind=BrokerEnum.MEMORY_QUEUE
))
```

### 3. 获取当前任务信息

```python
from funboost import fct

@boost(BoosterParams(queue_name="xxx"))
def my_task(x):
    print(f"Task ID: {fct.task_id}")
    print(f"Run times: {fct.function_result_status.run_times}")
    print(f"Params: {fct.function_params}")
```

### 4. 查看队列状态

```python
from funboost import BoostersManager

# 获取所有队列名
queues = BoostersManager.get_all_queues()
print(queues)

# 获取 Booster 对象
booster = BoostersManager.get_booster("queue_name")
```
