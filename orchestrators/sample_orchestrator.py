from typing import Dict, Any, Optional
from azure.durable_functions import DurableOrchestrationContext

from application.app import app, retry_opts
from utils.exceptions import PlanNotFoundError, IndexerProcessError, log_exception
from utils.template_manager import TemplateManager
from utils.log_manager import logger, log_orch_event


@app.function_name(name="sample_orchestrator")
@app.orchestration_trigger(context_name="context")
def sample_orchestrator(context: DurableOrchestrationContext):
    """
    Main Orchestrator - YAML 플랜에 정의된 순서에 따라 단계별로 sub orchestrator를 실행합니다.
    
    구조:
    - Main Orchestrator (이 함수) → Sub Orchestrator 호출
    - Sub Orchestrator → Activity 호출
    - Activity → 실제 작업 수행
    
    입력 예시:
    {
        "category_code": "sample",
        "file_extension": "pdf",
        "file_path": {"pdf": "documents/sample.pdf"},
        "document_id": "doc-123",
        ... 기타 컨텍스트 필드들
    }
    """
    # 입력 검증 및 컨텍스트 맵 생성
    raw_input = context.get_input() or {}
    context_map = dict(raw_input)
    instance_id = context.instance_id
    
    category_code = context_map.get("category_code", "sample")
    file_extension = context_map.get("file_extension", "pdf")
    document_id = context_map.get("document_id", "")
    
    log_orch_event(
        message="Sample orchestrator started",
        instance_id=instance_id,
        status="Started",
        orchestrator="sample_orchestrator",
        document_id=document_id
    )
    
    # 플랜 로딩
    tm = TemplateManager(plans_dir="plans")
    plan = tm.load_plan(category_code, file_extension)
    
    if not plan:
        error_msg = f"플랜이 없습니다: category_code={category_code}, file_extension={file_extension}"
        log_orch_event(
            message=error_msg,
            instance_id=instance_id,
            status="Failed",
            orchestrator="sample_orchestrator",
            error=error_msg,
            document_id=document_id
        )
        raise PlanNotFoundError(error_msg)
    
    # 단계별 실행
    results = {}
    pipeline_failed = False
    
    for stage_name, stage_conf in plan.items():
        # 주석 처리된 단계는 건너뛰기
        if stage_name.startswith("#"):
            continue
            
        orchestrator_name = stage_conf.get("orchestrator_name")
        if not orchestrator_name:
            logger.warning(f"Stage '{stage_name}'에 orchestrator_name이 없습니다. 건너뜁니다.")
            continue
        
        # 템플릿 해석을 통한 입력 생성
        raw_inputs = stage_conf.get("orchestrator_input", {})
        payload = {}
        
        for key, val in raw_inputs.items():
            payload[key] = tm.resolve_template(val, context_map, results)
        
        # 상태 업데이트
        context.set_custom_status({
            "stage": stage_name,
            "orchestrator": orchestrator_name,
            "status": "Running"
        })
        
        log_orch_event(
            message=f"Stage '{stage_name}' 실행 시작",
            instance_id=instance_id,
            status="Running",
            orchestrator="sample_orchestrator",
            sub_orchestrator=orchestrator_name,
            activity=stage_name,
            document_id=document_id
        )
        
        try:
            # Sub-orchestrator 호출
            res = yield context.call_sub_orchestrator_with_retry(
                name=orchestrator_name,
                input_={**payload, "document_id": document_id},
                retry_options=retry_opts,
            )
            
            # 결과 확인
            if res and isinstance(res, dict) and res.get("success") is False:
                reason = res.get("error", "Unknown error")
                pipeline_failed = True
                
                context.set_custom_status({
                    "stage": stage_name,
                    "orchestrator": orchestrator_name,
                    "status": "Failed",
                    "reason": reason
                })
                
                log_orch_event(
                    message=f"Stage '{stage_name}' 실패",
                    instance_id=instance_id,
                    status="Failed",
                    orchestrator="sample_orchestrator",
                    sub_orchestrator=orchestrator_name,
                    activity=stage_name,
                    error=reason,
                    document_id=document_id
                )
                
                raise RuntimeError(f"Stage '{stage_name}' failed: {reason}")
            else:
                # 성공
                results[stage_name] = res
                context.set_custom_status({
                    "stage": stage_name,
                    "orchestrator": orchestrator_name,
                    "status": "Completed"
                })
                
                log_orch_event(
                    message=f"Stage '{stage_name}' 완료",
                    instance_id=instance_id,
                    status="Completed",
                    orchestrator="sample_orchestrator",
                    sub_orchestrator=orchestrator_name,
                    activity=stage_name,
                    document_id=document_id
                )
                
        except IndexerProcessError:
            error_msg = log_exception()
            pipeline_failed = True
            
            context.set_custom_status({
                "stage": stage_name,
                "orchestrator": orchestrator_name,
                "status": "Failed",
                "reason": error_msg
            })
            
            log_orch_event(
                message=f"Stage '{stage_name}' 예외 발생",
                instance_id=instance_id,
                status="Failed",
                orchestrator="sample_orchestrator",
                sub_orchestrator=orchestrator_name,
                activity=stage_name,
                error=error_msg,
                document_id=document_id
            )
            
            raise
    
    # 전체 파이프라인 성공
    if not pipeline_failed:
        log_orch_event(
            message="Sample orchestrator completed successfully",
            instance_id=instance_id,
            status="Completed",
            orchestrator="sample_orchestrator",
            document_id=document_id
        )
    
    logger.info(f"Orchestrator results: {results}")
    return results

