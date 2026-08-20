"""
FAST-LIO2 + Livox Mid-360S — launch único.

Sobe o driver em formato CustomMsg (xfer_format=1, exigido pelo FAST-LIO2)
e o nó de mapeamento, opcionalmente com RViz2.

Uso:
    ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py
    ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py rviz:=false
    ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py driver:=false use_sim_time:=true
        (driver:=false + use_sim_time:=true = rodar sobre um bag gravado)
"""
import os

from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.conditions import IfCondition
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node

# ---- config do sensor: o mesmo JSON usado pelo driver puro ----
DRIVER_SHARE = get_package_share_directory('livox_ros_driver2')
USER_CONFIG = os.path.join(DRIVER_SHARE, 'config', 'MID360s_config.json')

# ---- config do FAST-LIO2 ----
FASTLIO_SHARE = get_package_share_directory('fast_lio')
FASTLIO_CFG = os.path.join(FASTLIO_SHARE, 'config', 'mid360s_fastlio.yaml')
FASTLIO_RVIZ = os.path.join(FASTLIO_SHARE, 'rviz', 'fastlio.rviz')

# xfer_format=1 (CustomMsg) é OBRIGATÓRIO: o FAST-LIO2 com lidar_type=1
# assina livox_ros_driver2/msg/CustomMsg, não PointCloud2.
DRIVER_PARAMS = [
    {'xfer_format': 1},
    {'multi_topic': 0},
    {'data_src': 0},
    {'publish_freq': 10.0},
    {'output_data_type': 0},
    {'frame_id': 'livox_frame'},
    {'lvx_file_path': '/root/mapas/livox_test.lvx'},
    {'user_config_path': USER_CONFIG},
    {'cmdline_input_bd_code': 'livox0000000001'},
]


def generate_launch_description():
    use_sim_time = LaunchConfiguration('use_sim_time')
    usar_rviz = LaunchConfiguration('rviz')
    usar_driver = LaunchConfiguration('driver')

    return LaunchDescription([
        DeclareLaunchArgument('use_sim_time', default_value='false',
                              description='true ao reproduzir um bag'),
        DeclareLaunchArgument('rviz', default_value='true',
                              description='abrir o RViz2 junto'),
        DeclareLaunchArgument('driver', default_value='true',
                              description='false para rodar sobre um bag'),

        Node(
            package='livox_ros_driver2',
            executable='livox_ros_driver2_node',
            name='livox_lidar_publisher',
            output='screen',
            parameters=DRIVER_PARAMS,
            condition=IfCondition(usar_driver),
        ),
        Node(
            package='fast_lio',
            executable='fastlio_mapping',
            name='fastlio_mapping',
            output='screen',
            parameters=[FASTLIO_CFG, {'use_sim_time': use_sim_time}],
        ),
        Node(
            package='rviz2',
            executable='rviz2',
            name='rviz2',
            arguments=['-d', FASTLIO_RVIZ],
            parameters=[{'use_sim_time': use_sim_time}],
            condition=IfCondition(usar_rviz),
        ),
    ])
