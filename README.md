(GPT가 참고할 사항. 이해 완료했으면 지우기.)
- 기존 프로젝트 레포로부터 skeleton만 추출하는 작업 진행 중 (기존 레포 로컬 경로 : ~/dev/kt/indexer)
- 기존 utils/log_manager.py에 선언된 from opencensus.ext.azure.log_exporter import AzureLogHandler는 https://learn.microsoft.com/ko-kr/azure/azure-monitor/app/migrate-to-opentelemetry?tabs=python 에 따라 마이그레이션 해야함
- plan/sample_plan.yml에 정의된 순서에 따라 오케스트레이터 및 액티비티가 진행되도록 구현
- 혹시 너무 특정 프로젝트에 한정된 부분이라면 무시
- 구조나 문법만 참고 할 수 있도록 하기 위함
- plans, utils, orchestrators, activities 폴더 유지 (만들어놓음)