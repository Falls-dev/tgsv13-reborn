import { type CSSProperties, useState } from 'react';
import {
  Box,
  Button,
  Icon,
  Input,
  NoticeBox,
  Section,
  Stack,
  Table,
  Tooltip,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { type NTOSData, NtosWindow } from '../layouts/NtosWindow';

export type ManifestEntry = {
  name: string;
  rank: string;
};

export type ManifestDepartment = {
  id: string;
  name: string;
  entries: ManifestEntry[];
};

export type NtosCrewManifestData = NTOSData & {
  station_name?: string | null;
  has_printer?: BooleanLike;
  departments?: ManifestDepartment[];
};

const DEPARTMENT_COLORS: Record<string, string> = {
  command: '#526aff',
  support: '#78789b',
  science: '#c084fc',
  security: '#ef4444',
  medical: '#14b8a6',
  engineering: '#f59e0b',
  supply: '#c49a52',
  exploration: '#22c55e',
  service: '#84cc16',
  civilian: '#94a3b8',
  misc: '#c38312',
  silicon: '#a855f7',
};

const CAPTAIN_ROLES = new Set(['Captain', 'Commanding Officer']);

const HEAD_ROLES = new Set([
  'Executive Officer',
  'Head of Personnel',
  'Head of Security',
  'Chief Engineer',
  'Research Director',
  'Chief Medical Officer',
  'Quartermaster',
]);

const RoleIcon = (props: { rank: string }) => {
  const { rank } = props;
  if (CAPTAIN_ROLES.has(rank)) {
    return (
      <Tooltip content={rank} position="bottom">
        <Icon className="CrewManifest__Icon--Command" name="star" />
      </Tooltip>
    );
  }
  if (HEAD_ROLES.has(rank)) {
    return (
      <Tooltip content="Member of command" position="bottom">
        <Icon className="CrewManifest__Icon--Command" name="chevron-up" />
      </Tooltip>
    );
  }
  return null;
};

export const NtosCrewManifest = () => {
  const { act, data } = useBackend<NtosCrewManifestData>();
  const [filterText, setFilterText] = useState('');

  const { station_name, has_printer, departments = [] } = data;

  const query = filterText.trim().toLowerCase();

  const filteredDepartments = departments
    .map((dept) => {
      const entries = (dept.entries ?? []).filter((entry) => {
        if (!query) {
          return true;
        }
        return (
          entry.name?.toLowerCase().includes(query) ||
          entry.rank?.toLowerCase().includes(query) ||
          dept.name?.toLowerCase().includes(query)
        );
      });
      return { ...dept, entries };
    })
    .filter((dept) => dept.entries.length > 0);

  const totalCrew = departments.reduce(
    (sum, dept) => sum + (dept.entries?.length ?? 0),
    0,
  );
  const shownCrew = filteredDepartments.reduce(
    (sum, dept) => sum + dept.entries.length,
    0,
  );

  const windowTitle = station_name
    ? `${station_name} â€” Crew Manifest`
    : 'Crew Manifest';

  return (
    <NtosWindow width={530} height={620} title={windowTitle}>
      <NtosWindow.Content scrollable>
        <Stack vertical g={1}>
          <Stack.Item>
            <Section>
              <Stack align="center" g={1}>
                <Stack.Item grow>
                  <Input
                    fluid
                    placeholder="Filter by name, position, or department…"
                    value={filterText}
                    onChange={setFilterText}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="print"
                    disabled={!has_printer}
                    tooltip={
                      has_printer
                        ? 'Print crew manifest'
                        : 'No printer installed'
                    }
                    onClick={() => act('PRG_print')}
                  >
                    Print
                  </Button>
                </Stack.Item>
              </Stack>
              <Box mt={0.5} color="label" fontSize={0.9}>
                {query
                  ? `Showing ${shownCrew} of ${totalCrew} personnel`
                  : `Total personnel: ${totalCrew}`}
              </Box>
            </Section>
          </Stack.Item>

          {filteredDepartments.length === 0 ? (
            <Stack.Item>
              <NoticeBox info>
                {totalCrew === 0
                  ? 'No crew records are currently registered.'
                  : 'No crew members match the current filter.'}
              </NoticeBox>
            </Stack.Item>
          ) : (
            filteredDepartments.map((dept) => {
              const deptColor = DEPARTMENT_COLORS[dept.id] ?? '#94a3b8';
              return (
                <Stack.Item key={dept.id}>
                  <Section
                    className="CrewManifest__Section"
                    style={
                      {
                        '--department-color': deptColor,
                      } as CSSProperties
                    }
                    title={dept.name}
                    buttons={<Box color="label">{dept.entries.length}</Box>}
                  >
                    <Table>
                      {dept.entries.map((entry, idx) => (
                        <Table.Row
                          key={`${dept.id}-${idx}-${entry.name}-${entry.rank}`}
                          className="candystripe"
                        >
                          <Table.Cell
                            className="CrewManifest__Cell"
                            width="44%"
                          >
                            {entry.name}
                          </Table.Cell>
                          <Table.Cell
                            className="CrewManifest__Icons"
                            collapsing
                            width="24px"
                          >
                            <RoleIcon rank={entry.rank} />
                          </Table.Cell>
                          <Table.Cell
                            className="CrewManifest__Cell CrewManifest__Cell--Rank"
                            width="38%"
                          >
                            {entry.rank}
                          </Table.Cell>
                        </Table.Row>
                      ))}
                    </Table>
                  </Section>
                </Stack.Item>
              );
            })
          )}
        </Stack>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
